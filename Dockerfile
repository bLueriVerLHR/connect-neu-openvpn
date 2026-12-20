# Pin the current 3.25 point release. alpine:3.25 currently resolves to 3.25.1.
# Alpine 3.25 ships OpenSSH 10.6_p2-r0, which includes the CVE-2026-123158
# (*sshole) fix. apk upgrade pulls any later 3.25 security updates.
FROM alpine:3.25.1

RUN apk upgrade --no-cache \
    && apk add --no-cache openvpn iproute2 openssh-server tini \
    && mkdir -p /etc/ssh/sshd_config.d /root/.ssh /run/sshd \
    && chmod 700 /root/.ssh

COPY sshd_jump.conf /etc/ssh/sshd_config.d/00-jump.conf
COPY start-openvpn update-vpn-dns /usr/local/sbin/
# Strip CR so a Windows CRLF checkout still produces runnable scripts.
# Without this, "#!/bin/sh\r" makes exec fail with ENOENT under tini.
RUN sed -i 's/\r$//' \
        /usr/local/sbin/start-openvpn \
        /usr/local/sbin/update-vpn-dns \
        /etc/ssh/sshd_config.d/00-jump.conf \
    && chmod 0644 /etc/ssh/sshd_config.d/00-jump.conf \
    && chmod 0755 /usr/local/sbin/start-openvpn /usr/local/sbin/update-vpn-dns

# tini is PID 1 so sshd zombies are reaped and signals reach OpenVPN.
# This does not depend on the runtime supporting --init (wslc on WSL 2.9.3+).
ENTRYPOINT ["/sbin/tini", "--", "/usr/local/sbin/start-openvpn"]
