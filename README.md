FleetShare  Decentralized Truck Sharing Platform

FleetShare is a revolutionary blockchainbased platform that enables logistics companies to efficiently share unused fleet capacity through automated smart contract payments on the Stacks blockchain.

 Overview

FleetShare connects logistics companies with excess truck capacity to those needing additional transportation resources. Our smart contract system ensures secure, transparent, and automated transactions without intermediaries.

 Features

 Core Functionality
 Fleet Listing: Companies can list their available trucks with specifications (type, capacity, location, daily rates)
 Automated Rentals: Smart contractbased rental agreements with automatic payment processing
 Company Profiles: Verified company registration system with reputation tracking
 Platform Fees: Configurable platform fee structure (default 2.5%)
 Rental Management: Complete rental lifecycle from booking to completion

 Smart Contract Capabilities
 Secure Payments: STXbased payments with automatic fee distribution
 Fleet Availability: Realtime fleet availability management
 Rental Tracking: Comprehensive rental history and status tracking
 Company Verification: Admincontrolled company verification system
 Emergency Controls: Platform fee withdrawal and administrative functions

 Contract Functions

 Public Functions
registercompany(name)`  Register a new logistics company
listfleet(trucktype, capacitytons, location, dailyrate)`  List available fleet capacity
rentfleet(fleetid, days)`  Rent fleet capacity with automatic payment
completerental(rentalid)`  Mark rental as completed and free up fleet
updatefleetavailability(fleetid, available)`  Update fleet availability status

 ReadOnly Functions
getfleet(fleetid)`  Retrieve fleet information
getrental(rentalid)`  Retrieve rental details
getcompanyprofile(company)`  Get company profile and stats
calculateplatformfee(amount)`  Calculate platform fees for given amount

 Admin Functions
setplatformfeerate(newrate)`  Update platform fee percentage
verifycompany(company)`  Verify company status
withdrawplatformfees()`  Withdraw accumulated platform fees

 Data Structures

 Fleet
 Owner principal
 Truck type and specifications
 Capacity in tons
 Location
 Daily rental rate
 Availability status
 Creation timestamp

 Rental
 Fleet ID reference
 Renter and owner principals
 Start and end dates
 Total amount and payment status
 Rental status tracking
 Creation timestamp

 Company Profile
 Company name
 Verification status
 Total rental count
 Reputation score

 Getting Started

 Prerequisites
 Clarinet CLI installed
 Stacks wallet for testing
 Basic understanding of Clarity smart contracts

 Installation
1. Clone the repository
2. Runclarinet check` to verify contract syntax
3. Useclarinet console` for interactive testing
4. Deploy usingclarinet deploy`

 Testing
bash
clarinet check
clarinet test
clarinet console

📄 License
This project is licensed under the MIT License.
