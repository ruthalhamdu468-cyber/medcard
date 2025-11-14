
## Overview

MedCard is a blockchain-based emergency health card system that allows users to securely store and share verified medical history information. This system enables patients to maintain control over their medical records while allowing authorized healthcare providers to access critical information during emergencies.

## Features

- **Patient Registration**: Create and manage personal health profiles on the blockchain
- **Medical Record Management**: Store comprehensive medical history including allergies, medications, conditions, and blood type
- **Emergency Access**: Grant temporary access to healthcare providers during emergencies
- **Access Control**: Patients control who can view their medical information
- **Audit Trail**: All access to medical records is logged for transparency
- **Immutable History**: Medical records are permanently stored with version control
- **Emergency Contact Management**: Store and update emergency contact information

## Smart Contract Functions

### Patient Management
- `register-patient`: Register a new patient with basic information
- `update-patient-info`: Update patient demographics
- `add-emergency-contact`: Add emergency contact details
- `get-patient-profile`: Retrieve patient basic information

### Medical Records
- `add-medical-record`: Add new medical history entry
- `add-allergy`: Record patient allergies
- `add-medication`: Record current medications
- `add-condition`: Record medical conditions
- `update-blood-type`: Update blood type information

### Access Control
- `grant-access`: Patient grants access to a healthcare provider
- `revoke-access`: Patient revokes provider access
- `request-emergency-access`: Provider requests emergency access
- `approve-emergency-access`: Patient approves emergency access request

### Data Retrieval
- `get-medical-records`: Retrieve all medical records (requires authorization)
- `get-allergies`: View patient allergies (requires authorization)
- `get-medications`: View current medications (requires authorization)
- `get-conditions`: View medical conditions (requires authorization)
- `get-access-log`: View access history

## Data Privacy

All medical data is stored on-chain with access controlled by the patient. Only authorized healthcare providers with active access grants can retrieve sensitive medical information.

## Setup

1. Install Clarinet: `brew install clarinet`
2. Clone this repository
3. Navigate to project directory: `cd medcard`
4. Check contracts: `clarinet check`
5. Run tests: `clarinet test`

## Project Structure

```
medcard/
├── contracts/
│   └── medcard.clar          # Main smart contract
├── tests/
│   └── medcard.test.ts       # Contract tests
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── docs/
│   ├── pr-description.md
│   ├── pr-title.txt
│   └── commit-message.txt
├── Clarinet.toml
├── package.json
└── README.md
```

## Usage Example

1. **Register as a patient**
```clarity
(contract-call? .medcard register-patient "John Doe" u35 "Male")
```

2. **Add medical information**
```clarity
(contract-call? .medcard add-allergy "Penicillin")
(contract-call? .medcard add-medication "Lisinopril 10mg")
(contract-call? .medcard update-blood-type "O+")
```

3. **Grant access to a provider**
```clarity
(contract-call? .medcard grant-access 'SP2PROVIDER...)
```

4. **Provider retrieves medical records**
```clarity
(contract-call? .medcard get-medical-records 'SP1PATIENT...)
```

## Security Considerations

- Only registered patients can manage their own records
- Access must be explicitly granted by patients
- All access attempts are logged
- Emergency access requires patient approval
- No cross-contract calls to maintain security isolation

## License

MIT License

## Contributing

Contributions are welcome! Please ensure all contracts pass `clarinet check` before submitting.
