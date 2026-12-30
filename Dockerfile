FROM jenkins/jenkins:lts-jdk21

USER root

# Install required tools: docker CLI + Chromium for Angular tests
RUN apt-get update && apt-get install -y lsb-release curl chromium \
    && curl -fsSLo /usr/share/keyrings/docker-archive-keyring.asc \
    https://download.docker.com/linux/debian/gpg \
    && echo "deb [arch=$(dpkg --print-architecture) \
    signed-by=/usr/share/keyrings/docker-archive-keyring.asc] \
    https://download.docker.com/linux/debian \
    $(lsb_release -cs) stable" > /etc/apt/sources.list.d/docker.list \
    && apt-get update && apt-get install -y docker-ce-cli \
    && rm -rf /var/lib/apt/lists/*

ENV CHROME_BIN=/usr/bin/chromium

USER jenkins

# Skip setup wizard
ENV JAVA_OPTS="-Djenkins.install.runSetupWizard=false"

# Install essential plugins
RUN jenkins-plugin-cli --plugins \
    git \
    workflow-aggregator \
    pipeline-stage-view \
    blueocean \
    docker-workflow \
    docker-compose-build-step \
    credentials \
    credentials-binding \
    mailer \
    junit \
    nodejs \
    configuration-as-code \
    job-dsl \
    pipeline-utility-steps \
    timestamper \
    ws-cleanup \
    dark-theme

# Init scripts run on every startup
COPY jenkins-init/create-admin.groovy /usr/share/jenkins/ref/init.groovy.d/create-admin.groovy
COPY jenkins-init/configure-tools.groovy /usr/share/jenkins/ref/init.groovy.d/configure-tools.groovy
