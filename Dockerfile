FROM alpine:3.25

RUN apk add --no-cache openvpn iproute2 openssh-server tini \
    && mkdir -p /etc/ssh/sshd_config.d /root/.ssh /run/sshd \
    && chmod 700 /root/.ssh

COPY sshd_jump.conf /etc/ssh/sshd_config.d/00-jump.conf
COPY start-openvpn update-vpn-dns /usr/local/sbin/
RUN chmod 0644 /etc/ssh/sshd_config.d/00-jump.conf \
    && chmod 0755 /usr/local/sbin/start-openvpn /usr/local/sbin/update-vpn-dns

# tini is PID 1 so sshd zombies are reaped and signals reach OpenVPN.
# This does not depend on the runtime supporting --init (wslc on WSL 2.9.3+).
ENTRYPOINT ["/sbin/tini", "--", "/usr/local/sbin/start-openvpn"]
