#!/bin/bash

# Test DoH Server Script
# Tests if a DoH server is working correctly

if [ -z "$1" ]; then
    echo "Usage: $0 <DoH Server URL>"
    echo "Example: $0 https://doh.cloudflare.workers.dev/dns-query"
    exit 1
fi

DOH_URL="$1"
echo "Testing DoH server: $DOH_URL"
echo ""

# Test 1: Simple GET request
echo "Test 1: Testing server reachability..."
HTTP_CODE=$(curl -s -o /dev/null -w "%{http_code}" "$DOH_URL" --max-time 5)
if [ "$HTTP_CODE" = "200" ] || [ "$HTTP_CODE" = "400" ] || [ "$HTTP_CODE" = "405" ]; then
    echo "✓ Server is reachable (HTTP $HTTP_CODE)"
else
    echo "✗ Server not reachable (HTTP $HTTP_CODE)"
    echo "  This might indicate the server is down or the URL is incorrect"
fi
echo ""

# Test 2: DoH query using curl
echo "Test 2: Testing DoH query..."
# Create a simple DNS query for example.com (A record)
# This is a minimal DNS query packet
DNS_QUERY=$(echo -n -e '\x12\x34\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x07\x65\x78\x61\x6d\x70\x6c\x65\x03\x63\x6f\x6d\x00\x00\x01\x00\x01' | base64 | tr -d '\n' | sed 's/+/-/g' | sed 's/\//_/g' | sed 's/=//g')

RESPONSE=$(curl -s -X GET "$DOH_URL?dns=$DNS_QUERY" \
    -H "Accept: application/dns-message" \
    --max-time 10)

if [ -n "$RESPONSE" ] && [ ${#RESPONSE} -gt 10 ]; then
    echo "✓ DoH GET query successful"
    echo "  Response length: ${#RESPONSE} bytes"
else
    echo "✗ DoH GET query failed"
    echo "  Trying POST method..."
    
    # Try POST
    DNS_QUERY_B64=$(echo -n -e '\x12\x34\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x07\x65\x78\x61\x6d\x70\x6c\x65\x03\x63\x6f\x6d\x00\x00\x01\x00\x01' | base64)
    RESPONSE=$(curl -s -X POST "$DOH_URL" \
        -H "Content-Type: application/dns-message" \
        -H "Accept: application/dns-message" \
        --data-binary "$(echo "$DNS_QUERY_B64" | base64 -d)" \
        --max-time 10)
    
    if [ -n "$RESPONSE" ] && [ ${#RESPONSE} -gt 10 ]; then
        echo "✓ DoH POST query successful"
        echo "  Response length: ${#RESPONSE} bytes"
    else
        echo "✗ DoH POST query also failed"
        echo "  The server might not support DoH or there's a network issue"
    fi
fi
echo ""

# Test 3: Check if it's a Cloudflare Workers endpoint
if echo "$DOH_URL" | grep -q "workers.dev"; then
    echo "Note: This appears to be a Cloudflare Workers endpoint"
    echo "  Make sure the Worker is properly configured to handle DoH requests"
    echo "  The Worker should accept GET and POST requests with 'dns' parameter"
fi

echo ""
echo "If tests fail, check:"
echo "1. The DoH server URL is correct"
echo "2. The server is running and accessible"
echo "3. The server supports DoH protocol (RFC 8484)"
echo "4. There are no firewall or network restrictions"

