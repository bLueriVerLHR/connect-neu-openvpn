FROM alpine:latest

RUN apk add --no-cache openvpn iproute2 openssh

COPY --chmod=0755 start-openvpn update-vpn-dns /usr/local/sbin/

ENTRYPOINT ["/usr/local/sbin/start-openvpn"]
