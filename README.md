
A decentralized funding platform enabling students to raise capital for academic projects with milestone-based fund releases. This smart contract handles project registration, fund contributions, milestone tracking, and automatic disbursement upon milestone completion.

## Overview

Students create funding campaigns for their university projects with defined milestones and funding goals. Contributors can back projects they believe in, and funds are released incrementally as students complete and verify each milestone. This ensures accountability and progress tracking throughout the project lifecycle.

## Core Features

### Project Creation
- Students register projects with title, description, and funding target
- Define multiple milestones with specific funding allocations
- Set project deadlines and milestone schedules
- Track project owner and creation timestamp

### Contribution System
- Contributors can back projects with STX tokens
- Track individual contributor amounts
- Calculate total funds raised per project
- Enforce contribution limits and deadlines

### Milestone Management
- Define milestone descriptions and fund percentages
- Mark milestones as completed by project owner
- Verify milestone completion through voting mechanism
- Track milestone completion timestamps

### Fund Distribution
- Automatic fund release upon milestone completion
- Calculate milestone-specific amounts from total raised
- Transfer funds directly to project owner
- Maintain transparent audit trail

### Project Status Tracking
- Active, Funded, Completed, and Failed states
- Automatic status transitions based on conditions
- Deadline enforcement
- Refund mechanism for failed projects

## Contract Functions

### Write Functions
- `create-project` - Register new funding project
- `add-milestone` - Define project milestones
- `contribute` - Back a project with funds
- `complete-milestone` - Mark milestone as done
- `verify-milestone` - Approve milestone completion
- `claim-milestone-funds` - Release funds for completed milestone
- `request-refund` - Reclaim funds from failed projects
- `cancel-project` - Terminate project by owner

### Read Functions
- `get-project` - Retrieve project details
- `get-milestone` - Fetch milestone information
- `get-contribution` - View contributor data
- `get-project-total-raised` - Calculate total contributions
- `get-milestone-allocation` - Compute milestone fund amount
- `get-project-status` - Check current project state
- `is-milestone-claimable` - Verify fund release eligibility

## Usage

### Creating a Project
```clarity
(create-project 
  u"Sustainable Energy Research" 
  u"Developing solar panel efficiency models" 
  u1000000 
  u100)
```

### Adding Milestones
```clarity
(add-milestone u1 u1 u"Literature review complete" u25)
(add-milestone u1 u2 u"Prototype built" u35)
(add-milestone u1 u3 u"Testing and validation" u40)
```

### Contributing to Projects
```clarity
(contribute u1 u50000)
```

### Completing Milestones
```clarity
(complete-milestone u1 u1)
(verify-milestone u1 u1)
(claim-milestone-funds u1 u1)
```

## Security Considerations

- Only project owners can mark milestones complete
- Milestone verification prevents premature fund release
- Contribution deadlines prevent indefinite funding periods
- Refund mechanism protects contributor interests
- State validation ensures proper workflow adherence

## Development

Built with Clarity smart contract language for the Stacks blockchain. Uses Clarinet for development, testing, and deployment.

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for testing

### Testing
```bash
clarinet check
clarinet test
```

## Data Structures

### Project
- Project ID
- Owner address
- Title and description
- Funding goal and amount raised
- Deadline and creation block
- Status flag

### Milestone
- Milestone ID
- Project reference
- Description
- Funding percentage
- Completion status
- Verification status
- Completion block height

### Contribution
- Project and contributor references
- Amount contributed
- Contribution timestamp
- Refund status

## License

Open source - Educational use
