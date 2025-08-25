# Seasonal Retail Staffing & Workforce Coordination System

A comprehensive blockchain-based system for managing seasonal retail workforce operations using Clarity smart contracts.

## Overview

This system provides a decentralized solution for seasonal retail businesses to manage their temporary workforce efficiently. It handles the complete lifecycle of seasonal employment from recruitment to payment processing.

## Core Features

### 1. Worker Management (`worker-registry.clar`)
- Worker registration and profile management
- Skill verification and certification tracking
- Background check status and documentation
- Worker availability and preferences

### 2. Shift Scheduling (`shift-scheduler.clar`)
- Dynamic shift creation and management
- Worker assignment and availability matching
- Shift swapping and coverage requests
- Real-time schedule updates

### 3. Performance Tracking (`performance-tracker.clar`)
- Performance metrics and KPI tracking
- Supervisor evaluations and feedback
- Achievement badges and recognition
- Performance-based incentives

### 4. Payment Processing (`payment-processor.clar`)
- Automated payroll calculations
- Tax documentation and withholding
- Performance bonuses and incentives
- Payment history and reporting

### 5. Training Coordination (`training-coordinator.clar`)
- Training module management
- Skill development tracking
- Certification requirements
- Training completion verification

## System Architecture

The system consists of five interconnected smart contracts that work together to provide a complete workforce management solution:

\`\`\`
┌─────────────────┐    ┌─────────────────┐    ┌─────────────────┐
│ Worker Registry │────│ Shift Scheduler │────│Performance Track│
└─────────────────┘    └─────────────────┘    └─────────────────┘
│                       │                       │
│              ┌─────────────────┐              │
└──────────────│Payment Processor│──────────────┘
└─────────────────┘
│
┌─────────────────┐
│Training Coord.  │
└─────────────────┘
\`\`\`

## Data Types

### Worker Profile
- `worker-id`: Unique identifier
- `name`: Worker full name
- `contact-info`: Contact details
- `skills`: List of verified skills
- `availability`: Available time slots
- `status`: Current employment status

### Shift Information
- `shift-id`: Unique shift identifier
- `date`: Shift date
- `start-time`: Shift start time
- `end-time`: Shift end time
- `required-skills`: Skills needed for shift
- `assigned-worker`: Assigned worker ID
- `status`: Shift status (open, assigned, completed)

### Performance Metrics
- `worker-id`: Worker identifier
- `rating`: Performance rating (1-10)
- `completed-shifts`: Number of completed shifts
- `punctuality-score`: Punctuality rating
- `customer-feedback`: Customer service rating

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm for testing
- Basic understanding of Clarity smart contracts

### Installation

1. Clone the repository
2. Install dependencies:
   \`\`\`bash
   npm install
   \`\`\`

3. Run tests:
   \`\`\`bash
   npm test
   \`\`\`

4. Deploy contracts:
   \`\`\`bash
   clarinet deploy
   \`\`\`

## Usage Examples

### Register a New Worker
```clarity
(contract-call? .worker-registry register-worker 
  "John Doe" 
  "john@email.com" 
  (list "cashier" "customer-service"))
