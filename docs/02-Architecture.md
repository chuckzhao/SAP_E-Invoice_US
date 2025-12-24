# SAP E-Invoicing Architecture Guide

## High-Level Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                    SAP DRC Architecture                          │
├─────────────────────────────────────────────────────────────────┤
│                                                                   │
│  ┌─────────────────────────────────────────────────────────┐   │
│  │         BACKEND COMPONENT (On-Premise)                   │   │
│  ├─────────────────────────────────────────────────────────┤   │
│  │  • SAP ECC / SAP S/4HANA                                │   │
│  │  • eDocument Framework                                   │   │
│  │  • Application Interface Framework (AIF)                │   │
│  │  • eDocument Cockpit (Transaction: EDOC_COCKPIT)        │   │
│  └──────────────────┬──────────────────────────────────────┘   │
│                     │ SAP Cloud Connector                        │
│                     ↓                                             │
│  ┌─────────────────────────────────────────────────────────┐   │
│  │         CLOUD COMPONENT (SAP BTP)                        │   │
│  ├─────────────────────────────────────────────────────────┤   │
│  │  • Compliance Integration Component                      │   │
│  │  • SAP Cloud Platform Integration (CPI)                 │   │
│  └──────────────────┬──────────────────────────────────────┘   │
│                     ↓                                             │
│  ┌─────────────────────────────────────────────────────────┐   │
│  │         EXTERNAL SYSTEMS                                 │   │
│  │  • Trading Partner Networks (DBNAlliance, Peppol)       │   │
│  │  • SAP Business Network / Ariba                         │   │
│  └─────────────────────────────────────────────────────────┘   │
└─────────────────────────────────────────────────────────────────┘
```

## Backend Components

### 1. eDocument Framework

**Purpose:** Core engine for electronic document creation

**Key Database Tables:**
- `EDOTYPE` - eDocument type definitions
- `T003EDOC` - Accounting document associations
- `TVFKEDOC` - Billing document associations
- `EDOCOMPANYACTIV` - Company code activation

**Transaction Codes:**
- `EDOC_COCKPIT` - Main monitoring interface
- `FIBF` - BTE assignment

### 2. Application Interface Framework (AIF)

**Capabilities:**
1. **Structure Mapping** - Convert SAP to external formats
2. **Value Mapping** - Field-level transformations
3. **Fix Values** - Code list mappings
4. **Error Handling** - Real-time error detection

**Configuration Transaction:** `/AIF/CUST`

### 3. SAP Cloud Connector

**Architecture:**
- Acts as reverse invoke proxy
- Operates from inside corporate network
- All connections outbound (firewall-friendly)

**Default Access:** http://localhost:8443

## Data Flow Process

### Complete Invoice Flow

```
Step 1: Document Creation in SAP
  └─> User creates invoice in FI/SD
  └─> Invoice posted to accounting

Step 2: BTE Trigger
  └─> BTE triggered after posting
  └─> Check company code activation

Step 3: eDocument Creation
  └─> eDocument Framework creates instance
  └─> Data extracted from source

Step 4: BAdI Processing
  └─> EDOC_INTERFACE_CONNECTOR called
  └─> Determines interface type

Step 5: AIF Transformation
  └─> SAP data → XML/UBL format
  └─> Validation checks performed

Step 6: Cloud Connector Transfer
  └─> Secure tunnel to SAP BTP
  └─> Transfer to CPI

Step 7: Format Transformation (BTP)
  └─> Convert to network-specific format
  └─> Apply digital signature (if needed)

Step 8: Transmission via CPI
  └─> Send to trading partner network

Step 9: Status Update
  └─> Update eDocument status
  └─> Send notifications

Step 10: Archiving
  └─> Archive for compliance
  └─> Maintain audit trail
```

## US-Specific Architecture Considerations

### DBNAlliance Integration

**Protocol:** AS4  
**Format:** UBL 2.3  
**Identifiers:** EIN, DUNS, GLN

**Key Features:**
- No government portal required
- Direct business-to-business exchange
- Flexible format support
- Support for US payment methods

### Network Topology

```
┌──────────────┐         ┌──────────────┐
│  Your SAP    │────────→│  Access Point│
│  System      │         │  Provider    │
└──────────────┘         └──────┬───────┘
                                │
                         DBNAlliance
                          Network
                                │
                         ┌──────┴───────┐
                         │  Trading     │
                         │  Partner AP  │
                         └──────┬───────┘
                                │
                         ┌──────┴───────┐
                         │  Customer    │
                         │  System      │
                         └──────────────┘
```

## Cloud Component Details

### SAP Cloud Platform Integration (CPI)

**Integration Flow Components:**
- Message routing
- Protocol conversion (AS4, cXML, SOAP)
- Format transformation
- Security (encryption, signatures)
- Error handling

**Monitoring:**
- Message tracking
- Performance metrics
- Error logs
- Audit trails

## Security Architecture

### Authentication Layers

1. **Cloud Connector:** Certificate or OAuth2
2. **BTP:** SAML 2.0 or OAuth2
3. **Trading Partner:** Certificate-based

### Data Protection

- TLS 1.2+ for transport encryption
- XMLDSig for document signatures
- Secure credential storage in BTP
- Audit logging at all layers

## Scalability Considerations

**High Volume Processing:**
- Batch processing via background jobs
- Parallel processing in AIF
- Message queuing in CPI
- Load balancing at access point

**Recommended Architecture for Different Volumes:**

| Volume/Month | Architecture |
|--------------|--------------|
| < 1,000 | Single Cloud Connector, Standard CPI |
| 1,000 - 10,000 | Redundant Cloud Connectors, Standard CPI |
| 10,000 - 100,000 | HA Cloud Connectors, CPI with load balancing |
| > 100,000 | Enterprise architecture with dedicated infrastructure |

---

For implementation details, see [Configuration Guide](03-Configuration.md)
