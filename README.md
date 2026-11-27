# ClarityCV — Advanced Interactive Computer Vision Pipeline

![Logo placeholder](./assets/Logo.png)

ClarityCV is a modern, real-time computer vision workspace that bridges the gap between raw algorithmic power and intuitive design. Whether you are performing surgical image filtering, balancing contrast with histogram equalization, pinpointing geometry with Harris Corner detection, or executing precise pixel segmentation—ClarityCV makes deterministic, high-performance digital image processing accessible and visually stunning.

[![Build Status](https://img.shields.io/badge/build-passing-brightgreen.svg)](#)
[![License](https://img.shields.io/badge/license-MIT-blue.svg)](#)
[![UI Preview](https://img.shields.io/badge/UI%20preview-Vercel-black.svg)](https://clarity-cv-khalaf649s-projects.vercel.app)



## Screenshot Gallery

### Core Interface

These screenshots showcase the main ClarityCV workspace, designed for maximum visibility and effortless control:

![Main Interface (Full Workspace)](./assets/Dashboard.png)

---

### Media & Feature Visualization

ClarityCV includes an array of real-time viewers for deep visual analysis and transformation:

**Spatial Filters** — original, noisy, and filtered images, plus Sobel edge maps (X, Y, combined)

![Spatial Filters: noise, filtering and edge detection](./assets/spatial-filters.png)

**Histogram & Equalization** — equalized image alongside its per-channel RGB histogram

![Histogram and equalization](./assets/histogram.png)

**Corner Detection** — Harris corners marked on the input image

![Harris corner detection](./assets/corner-detection.png)

**Advanced Segmentation** — K-means clustering, with the object in red and the background in green

![K-means segmentation](./assets/segmentation.png)

**Frequency Domain** — FFT spectrum and low-pass filtered result

![Frequency domain low-pass filtering](./assets/frequency-filters.png)

---

### 🎚️ Algorithms & Controls

Screens demonstrating our frictionless user interaction and workflow:

- **Algorithm Selector (Filter / Equalize / Segment / Detect)** — Users can seamlessly switch between mathematical models optimized for different visual tasks.
- **Histogram Equalization Enabled** — The pipeline automatically recalculates and balances pixel distributions for optimal image contrast.
- **Custom Filter Controls (Add / Remove Kernels)** — Users can build a custom processing pipeline by tweaking individual convolution matrices.
- **Live Harris Corner Detection** — Displays interactive, real-time overlays mapping key structural corners. Can be **shown or hidden** instantly depending on user preference.
- **Project Export / Reset** — Export your visual pipeline configurations or reset the workspace with a single click.

---

---

## Quick Pitch — Meet ClarityCV

**ClarityCV** is an interactive, browser-based computer vision laboratory built for both **enterprise research** and **algorithmic education**.  
It combines precise manual image processing tools with high-speed digital signal processing—giving you a comprehensive environment to analyze, transform, and understand visual data without relying on black-box AI models.

### It includes:

- **Precision Segmentation & Feature Extraction** Send images to a configurable backend and instantly receive _processed media_, _thresholded masks_, and _structural features_ (like Harris corners) tailored for your specific engineering use case.

- **Per-Task Media Pipelines** Maintain distinct processing layers for filtering, contrast enhancement, or object isolation—each operation features its own isolated visual data flow.

- **Real-Time Visual Analytics** Side-by-side media comparisons, spatial transformations, and a **linear vs. logarithmic histogram** toggle for deep-dive pixel analysis and professional grading.

- **Lightweight Project Sharing** A clean, standardized JSON project format that saves your convolution kernels, sensitivity thresholds, and pipeline presets for seamless team collaboration and reproducibility.

---

## Use Cases

- **Computer Vision Engineers & Robotics** Extract critical geometric features using Harris corner detection, map environment boundaries, and pre-process visual feeds for navigation algorithms.

- **Medical Imaging & Security Analysts** Apply advanced histogram equalization to low-contrast X-rays or security footage, enhancing edges and highlighting critical anomalies for human review.

- **Students & Researchers in DIP (Digital Image Processing)** Visualize convolution kernels, explore thresholding techniques, interpret histograms, and master real-time algorithmic computer vision concepts in an interactive playground.

---

## Table of contents

- [Live UI preview](#live-ui-preview)
- [Run the full app with Docker (recommended)](#run-the-full-app-with-docker-recommended)
- [Run as separate services (development)](#run-as-separate-services-development)
- [Architecture](#architecture)
- [Deploying](#deploying)

---

## Live UI preview

**https://clarity-cv-khalaf649s-projects.vercel.app**

> [!IMPORTANT]
> The Vercel deployment hosts **only the frontend UI**. It is **not connected to the backend**, so uploading an image and running an operation there will not produce output.
> To try the image processing, run the full app locally with Docker using the steps below. It takes one command.

---

## Run the full app with Docker (recommended)

A single Docker image contains the whole project: the Next.js UI, the C++ (OpenCV) processing server and the Python (FastAPI) service.

**Prerequisite:** [Docker Desktop](https://www.docker.com/products/docker-desktop/) installed and running.

```bash
git clone https://github.com/Khalaf649/ClarityCV.git
cd ClarityCV

# Build the all-in-one image (first build: ~15 min, later builds are cached)
docker build -t claritycv .

# Run it
docker run --rm -p 7860:7860 claritycv
```

Open **http://localhost:7860**, pick a tool from the sidebar, and click the image box to upload an image.

- Use a different port: `docker run --rm -p 8000:8000 -e PORT=8000 claritycv`
- Check that all services are up: `curl http://localhost:7860/api/health`
- Stop it with `Ctrl+C`, or `docker stop <container-id>` if you ran it with `-d`

---

## Run as separate services (development)

`docker-compose.yml` runs each service in its own container, which is handy when working on one of them:

```bash
docker compose up --build
```

| Service | URL |
|---|---|
| Frontend (UI) | http://localhost:3000 |
| C++ backend | http://localhost:8080 |
| Python service | http://localhost:8081 |

To run the UI with hot reload, start the two backends with `docker compose up backend python_service`, then:

```bash
cd frontend
npm install
npm run dev        # http://localhost:3000, proxies /api/* to localhost:8080 / :8081
```

---

## Architecture

```
Browser ──► Next.js frontend ──/api/*──► C++ backend (OpenCV)     filters, edges, histogram, FFT,
                                │                                  corners, SIFT, matching, contours, Hough
                                └──────► Python service (FastAPI)  segmentation, thresholding, face recognition
```

The frontend proxies every `/api/*` request on the server side ([`frontend/next.config.ts`](frontend/next.config.ts)), so the browser only ever talks to one origin. The backend addresses come from `BACKEND_URL` and `PYTHON_SERVICE_URL`, which default to `localhost:8080` and `localhost:8081`.

---

## Deploying

- **UI only (Vercel):** set the project's *Root Directory* to `frontend`. With no backend URLs configured, the UI loads but processing requests fail. This is the current public preview.
- **Full app:** deploy the root `Dockerfile` to any container host (Render, Railway, Fly.io, Google Cloud Run, ...). It listens on `$PORT`. [`render.yaml`](render.yaml) is a ready-made blueprint for Render. On the free tier the service sleeps after 15 minutes idle and takes about a minute to wake.
- **Vercel UI + hosted backends:** deploy `backend/` and `python_service/` as separate services, then set `BACKEND_URL` and `PYTHON_SERVICE_URL` in Vercel and redeploy. Next.js reads them at build time.
