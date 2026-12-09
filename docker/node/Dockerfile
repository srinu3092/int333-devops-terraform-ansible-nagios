FROM ubuntu:22.04

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y --no-install-recommends \
    openssh-server \
    sudo \
    python3 \
    python3-apt \
    iproute2 \
    procps \
    ca-certificates \
    && rm -rf /var/lib/apt/lists/*

# Create devops user with passwordless sudo
RUN useradd -m -s /bin/bash devops \
    && echo "devops ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/devops \
    && chmod 0440 /etc/sudoers.d/devops

# Configure OpenSSH server for key-based authentication
RUN mkdir -p /var/run/sshd /home/devops/.ssh \
    && sed -i 's/^#*PermitRootLogin.*/PermitRootLogin no/' /etc/ssh/sshd_config \
    && sed -i 's/^#*PubkeyAuthentication.*/PubkeyAuthentication yes/' /etc/ssh/sshd_config \
    && sed -i 's/^#*PasswordAuthentication.*/PasswordAuthentication no/' /etc/ssh/sshd_config \
    && echo "UseDNS no" >> /etc/ssh/sshd_config

COPY authorized_keys /home/devops/.ssh/authorized_keys

RUN chown -R devops:devops /home/devops/.ssh \
    && chmod 0700 /home/devops/.ssh \
    && chmod 0600 /home/devops/.ssh/authorized_keys

EXPOSE 22

CMD ["/usr/sbin/sshd", "-D", "-e"]
