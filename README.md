# 01buy - E-Commerce Microservices Platform & CI/CD Pipeline

This repository contains the source code for the **01buy** e-commerce platform, built using a **Spring Boot** microservices architecture and an **Angular** frontend. It is fully containerized with Docker and features an automated CI/CD pipeline managed by **Jenkins**.

---

## Architecture

| Component | Technology |
|-----------|-----------|
| **Backend** | Spring Boot 3 (Java 21) — 5 microservices |
| **Frontend** | Angular 19 with Angular Material |
| **Database** | MongoDB (per-service databases) |
| **Message Broker** | Apache Kafka + Zookeeper |
| **Service Discovery** | Netflix Eureka |
| **API Gateway** | Spring Cloud Gateway |
| **Reverse Proxy** | Nginx (HTTPS/SSL termination) |
| **Image Storage** | Cloudinary |
| **Authentication** | JWT (RS256 with RSA key pair) |
| **CI/CD** | Jenkins (Dockerized with Blue Ocean) |

### Microservices

- **discovery-server** — Eureka service registry
- **api-gateway** — Routes requests, handles CORS and JWT validation
- **user-service** — User registration, authentication, profile management
- **product-service** — Product CRUD operations
- **media-service** — Image upload/management via Cloudinary
- **jwt-common** — Shared JWT library used by all services

---

## CI/CD Pipeline Overview

The `Jenkinsfile` defines a fully automated **Declarative Pipeline** with 7 stages:

```
Checkout -> Build jwt-common -> Build Microservices -> Backend Tests -> Frontend Build -> Frontend Tests -> Deploy
```

| Stage | Description |
|-------|-------------|
| **Checkout Code** | Pulls the latest source code from GitHub |
| **Build Shared Library** | Compiles and installs `jwt-common` to the local Maven repository |
| **Build Microservices** | Compiles all 5 Spring Boot services with Maven |
| **Backend Tests** | Runs JUnit unit tests for api-gateway, user, product, and media services |
| **Frontend Build** | Installs npm dependencies and builds the Angular app |
| **Frontend Tests** | Runs Jasmine/Karma tests with ChromeHeadless |
| **Deploy** | Deploys via Docker Compose with health checks and automatic rollback |

### Pipeline Features

- **Automatic Trigger**: Builds trigger on Git push (via GitHub webhook) and SCM polling (every 5 minutes)
- **Automated Testing**: JUnit (backend) + Jasmine/Karma (frontend) — pipeline halts on test failure
- **Rollback Strategy**: If deployment or health check fails, all services are torn down automatically
- **Notifications**: Discord webhook + email notifications on success/failure
- **Parameterized Builds** (Bonus): `DEPLOY_ENV` (production/staging/development) and `CLEAR_CACHE` options
- **Test Reports**: JUnit XML reports are collected and stored in Jenkins

---

## Prerequisites

- **Docker** and **Docker Compose** installed
- **Git** installed
- **Node.js** (for local frontend development)
- A **Discord server** with a webhook URL (for notifications)
- A **GitHub account** with this repository

---

## Quick Start

### 1. Clone the Repository

```bash
git clone https://github.com/fahdaguenouz/mr-jenk.git
cd mr-jenk
```

### 2. Set Up Environment Variables

Create a `.env` file in the project root with the following variables:

```env
DB_USER=admin
DB_PASSWORD=adminpassword
CLOUDINARY_CLOUD_NAME=your_cloud_name
CLOUDINARY_API_KEY=your_api_key
CLOUDINARY_API_SECRET=your_api_secret
JWT_PRIVATE_KEY=your_rsa_private_key_base64
JWT_PUBLIC_KEY=your_rsa_public_key_base64
```

### 3. Generate SSL Certificates

```bash
mkdir -p certs
openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
  -keyout certs/key.pem -out certs/cert.pem \
  -subj "/CN=localhost"
```

### 4. Start Jenkins

```bash
docker compose up -d --build
```

Jenkins will be available at **http://localhost:9090**

### 5. Start the Application

```bash
docker compose -f docker-compose.app.yml --env-file .env up -d --build
```

### 6. Start the Frontend (Development)

```bash
cd frontend
npm install
npx ng serve --ssl --host 0.0.0.0 --port 4200
```


The frontend will be available at **https://localhost:4200**

### 7. Expose Jenkins with ngrok (for GitHub Webhooks)

```bash
ngrok http 9090
```

Copy the public URL and add `/github-webhook/` at the end when configuring the GitHub webhook.

---

## Jenkins Setup & Configuration

### Access Jenkins

- **URL**: http://localhost:9090
- **Username**: `admin`
- **Password**: `admin`

The setup wizard is disabled. Jenkins comes pre-configured with:
- JDK 21, Node.js 22, Docker CLI, Chromium (for Angular tests)
- Blue Ocean, Git, Pipeline, JUnit, NodeJS, Credentials, Dark Theme plugins

### Configure Jenkins Tools

1. Go to **Manage Jenkins** -> **Tools**
2. Verify **JDK-21** is configured (pointing to `/opt/java/openjdk`)
3. Verify **NodeJS-22** is configured (auto-install v22.12.0)

### Add Credentials

#### Secret File — Environment Variables (`buy01-env`)

1. Go to **Manage Jenkins** -> **Credentials** -> **(global)** -> **+ Add Credentials**
2. Kind: **Secret file**
3. File: Upload your `.env` file
4. ID: `buy01-env`
5. Description: `Buy01 Environment File`

#### Secret Text — Discord Webhook (`discord-webhook-url`)

1. Go to **Manage Jenkins** -> **Credentials** -> **(global)** -> **+ Add Credentials**
2. Kind: **Secret text**
3. Secret: Paste your Discord webhook URL
4. ID: `discord-webhook-url`
5. Description: `Discord Webhook URL`

> To create a Discord webhook: Open Discord -> Channel Settings -> Integrations -> Webhooks -> New Webhook -> Copy URL

### Create the Pipeline Job

1. Go to **Dashboard** -> **New Item**
2. Name: `buy01-pipeline`, Type: **Pipeline** -> OK
3. Under **Build Triggers**:
   - Check **GitHub hook trigger for GITScm polling**
   - Check **Poll SCM**, schedule: `H/5 * * * *`
4. Under **Pipeline**:
   - Definition: **Pipeline script from SCM**
   - SCM: **Git**
   - Repository URL: `https://github.com/fahdaguenouz/mr-jenk.git`
   - Branch: `*/main`
   - Script Path: `Jenkinsfile`
5. Click **Save**

### Set Up GitHub Webhook (Push-Triggered Builds)

Since Jenkins runs locally, GitHub cannot reach it directly. We use **ngrok** to create a secure tunnel that exposes your local Jenkins to the internet.

#### Step 1: Install ngrok

1. Create a free account at [https://ngrok.com](https://ngrok.com)
2. Install ngrok:

```bash
# Download and install
curl -sSL https://bin.equinox.io/c/bNyj1mQVY4c/ngrok-v3-stable-linux-amd64.tgz | sudo tar xz -C /usr/local/bin

# Add your auth token (from https://dashboard.ngrok.com/get-started/your-authtoken)
ngrok config add-authtoken YOUR_AUTH_TOKEN
```

#### Step 2: Start the Tunnel

```bash
ngrok http 9090
```

ngrok will display a public URL like:
```
Forwarding   https://abc123.ngrok-free.app -> http://localhost:9090
```

Copy the `https://...ngrok-free.app` URL — this is your public Jenkins URL.

> **Note**: The ngrok URL changes every time you restart ngrok (on the free plan). You will need to update the GitHub webhook URL each time.

#### Step 3: Add Webhook to GitHub

1. Go to **https://github.com/fahdaguenouz/mr-jenk/settings/hooks**
2. Click **Add webhook**
3. **Payload URL**: `https://YOUR_NGROK_URL/github-webhook/` (make sure to add `/github-webhook/` at the end)
4. **Content type**: `application/json`
5. **Secret**: Leave empty
6. **Events**: Select **Just the push event**
7. Click **Add webhook**

Now every `git push` will instantly trigger the Jenkins pipeline.

#### Alternative: smee.io (no install needed)

If you prefer not to install ngrok, you can use [smee.io](https://smee.io) — a webhook proxy made by GitHub:

```bash
# 1. Go to https://smee.io and click "Start a new channel" to get a URL
# 2. Run the client:
npx smee-client -u https://smee.io/YOUR_CHANNEL_ID -t http://localhost:9090/github-webhook/

# 3. Set the smee.io URL as the webhook Payload URL in GitHub
```

> **Note**: `localtunnel` does not work for webhooks — its interstitial splash page blocks automated requests and returns 403 errors.

### Configure Email Notifications (Optional)

1. Navigate to **Manage Jenkins** -> **System** -> **E-mail Notification**
2. Configure:
   - SMTP server: `smtp.gmail.com`
   - Use SMTP Authentication: Checked
   - User Name: Your email address
   - Password: A Gmail App Password (generate at Google Account -> Security -> App Passwords)
   - Use SSL: Checked
   - SMTP Port: `465`
3. Click **Save**

---

## Security

- **Dashboard Authorization**: Anonymous access is disabled. Only authenticated users can view pipelines, trigger builds, or access credentials
- **Secrets Management**: All sensitive data (API keys, passwords, webhook URLs) is stored in Jenkins Credentials — never hardcoded in the `Jenkinsfile`
- **Environment Variables**: The `.env` file is injected at runtime via the `buy01-env` Secret File credential
- **HTTPS**: Nginx handles SSL termination with self-signed certificates

---

## Parameterized Builds (Bonus)

When clicking **Build with Parameters** in Jenkins:

| Parameter | Type | Options | Description |
|-----------|------|---------|-------------|
| `DEPLOY_ENV` | Choice | production, staging, development | Target deployment environment |
| `CLEAR_CACHE` | Boolean | true/false | Prune Docker cache before building |

---

## Project Structure

```
mr-jenk/
├── backend/
│   ├── jwt-common/          # Shared JWT library (RS256)
│   ├── discovery-server/    # Eureka service registry
│   ├── api-gateway/         # Spring Cloud Gateway
│   ├── user-service/        # User management
│   ├── product-service/     # Product management
│   └── media-service/       # Image management (Cloudinary)
├── frontend/                # Angular 19 app
├── certs/                   # SSL certificates
├── jenkins-init/            # Groovy init scripts (admin user)
├── Dockerfile               # Jenkins image (JDK 21 + Chromium + Docker CLI)
├── docker-compose.yml       # Jenkins container
├── docker-compose.app.yml   # Application services
├── Jenkinsfile              # CI/CD pipeline definition
├── nginx.conf               # Reverse proxy config
└── .env                     # Environment variables (not committed)
```

---

## Troubleshooting

| Issue | Solution |
|-------|----------|
| Jenkins shows 404 on root | Remove `--prefix` from `JENKINS_OPTS` in docker-compose.yml |
| `jwt-common` not found during build | Ensure the "Build Shared Library" stage runs before microservices |
| Frontend tests fail with "Chrome not found" | Verify `CHROME_BIN=/usr/bin/chromium` is set in the Dockerfile |
| Webhook returns 403 | Use smee.io instead of localtunnel (splash page blocks webhooks) |
| Email notification fails | Configure SMTP in Manage Jenkins -> System, or the error is caught gracefully |
| Kafka `NodeExistsException` | Stop kafka/zookeeper, remove containers (`docker compose rm -f`), restart |
| Backend tests fail with connection errors | Tests excluding `*ApplicationTests` avoid needing live MongoDB/Kafka |
