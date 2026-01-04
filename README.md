# 📊 Data Analytics Platform (Dockerized)

An end-to-end, dockerized data analytics platform that ingests data from multiple sources into a centralized PostgreSQL data warehouse and exposes curated analytics via REST APIs using FastAPI.

---

## 🚀 Project Overview

This project demonstrates how to design and implement a scalable analytics system with:

- Centralized data warehouse
- Automated schema and data ingestion
- Analytical views for business metrics
- REST APIs for downstream consumers
- Fully dockerized local setup

The system is reproducible, extensible, and production-aligned.

---

## 🏗️ Architecture

CSV Sources (users, onboarding, transactions)  
→ PostgreSQL Data Warehouse (Dimensions + Fact + Views)  
→ FastAPI Analytics Service (Swagger / JSON APIs)

---

## 🧱 Tech Stack

| Layer | Technology |
|-----|-----------|
| Data Warehouse | PostgreSQL |
| API Layer | FastAPI |
| Containerization | Docker, Docker Compose |
| Language | Python |
| SQL | Analytical SQL, Window Functions |

---

## 📁 Project Structure

