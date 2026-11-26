# SmartEMI Advisor — Open Agentic Website (MVP Spec 0.2)

An implementation of the **Open Agentic Website (OAW) Specification (v0.2)** delivering automated loan intake, amortization math, and a prudential 40% debt-to-income (DTI) risk assessment.

---

## 🌟 Overview

SmartEMI Advisor operates as an Open Agentic Website:
1. **Machine-Discoverable Agent Manifest**: Serves `agent-manifest.json` at the root describing the agent's identity, entrypoint (`front_man: intake_coordinator`), external caller policies, and BYOK routing protocol.
2. **Two-Agent Cooperative Network**: Declared in `emi_advisor.network.json`:
   - **`intake_coordinator`** (Front Man): Ingests the borrower's query, extracts structured loan parameters, delegates financial calculations, and synthesizes clear guidance.
   - **`emi_calculator_agent`** (Worker): Computes the monthly amortization schedule, total interest, and checks if monthly EMI exceeds 40% of net monthly income (`exceeds_40_percent_risk`).
   - **Strict Field Boundaries**: Communication between agents enforces `allowed_fields` to prevent context leakage and guarantee schema adherence.
3. **Browser Runtime UI (`index.html`)**:
   - Dynamic discovery: Fetches and parses `agent-manifest.json` on initialization.
   - Interactive UI with 1-click test loan presets (Safe Loan vs. High Risk).
   - Real-time animated Multi-Agent Pipeline & Handoff Event Log.
   - Live Debt-to-Income (DTI) gauge visualizing safe vs. hazardous thresholds.
   - Client-side Bring Your Own Key (BYOK) privacy isolation.

---

## 🔒 BYOK Privacy & Isolation

Per the OAW Spec 0.2 standard:
- Sensitive API keys (`oaw_api_key`), endpoints (`oaw_base_url`), and model names (`oaw_model`) are stored **strictly in the user's browser `localStorage`**.
- Keys are never logged, forwarded to third-party backends, or persisted to disk.
- If no API key is supplied, the browser seamlessly falls back to the deterministic local amortization engine.

---

## 🚀 Getting Started

### 1. Run Locally with PowerShell

The included `server.ps1` runs a zero-dependency static HTTP server with CORS enabled and an integrated `/v1/chat/completions` mock endpoint:

```powershell
powershell -ExecutionPolicy Bypass -File .\server.ps1
```

Once started, open **`http://localhost:8080`** in your browser.

### 2. Verify Agent Discovery Endpoints

Test that autonomous external callers and web agents can inspect the specification:

```powershell
# 1. Discover the root agent manifest
curl.exe -s http://localhost:8080/agent-manifest.json

# 2. Inspect the agent network contract & allowed fields
curl.exe -s http://localhost:8080/emi_advisor.network.json
```

---

## 📁 Repository Structure

```
.
├── agent-manifest.json        # OAW Spec 0.2 Root Manifest
├── emi_advisor.network.json   # Two-Agent Network Definition & allowed_fields
├── index.html                 # Browser Runtime UI & Execution Pipeline
├── server.ps1                 # Local Static Web Server & Mock Endpoint
└── README.md                  # Project Documentation
```

---

## 📜 License

MIT License
