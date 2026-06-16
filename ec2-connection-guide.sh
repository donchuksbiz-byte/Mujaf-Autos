#!/bin/bash
################################################################################
# EC2 Instance Connection Setup Script
# This script helps you connect to your AWS EC2 instance
################################################################################

set -e

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function to print colored output
print_header() {
    echo -e "${BLUE}======================================${NC}"
    echo -e "${BLUE}$1${NC}"
    echo -e "${BLUE}======================================${NC}"
}

print_success() {
    echo -e "${GREEN}✓ $1${NC}"
}

print_error() {
    echo -e "${RED}✗ $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}⚠ $1${NC}"
}

print_info() {
    echo -e "${BLUE}ℹ $1${NC}"
}

################################################################################
# STEP 1: Validate Prerequisites
################################################################################
validate_prerequisites() {
    print_header "Step 1: Validating Prerequisites"
    
    # Check if SSH is installed
    if ! command -v ssh &> /dev/null; then
        print_error "SSH client is not installed"
        exit 1
    fi
    print_success "SSH client is installed"
    
    # Check if AWS CLI is installed
    if command -v aws &> /dev/null; then
        print_success "AWS CLI is installed"
    else
        print_warning "AWS CLI is not installed (optional but recommended)"
    fi
}

################################################################################
# STEP 2: Setup Key Pair
################################################################################
setup_key_pair() {
    print_header "Step 2: Setting Up Key Pair"
    
    read -p "Enter the path to your .pem key file (or press Enter to skip): " key_path
    
    if [ -z "$key_path" ]; then
        print_warning "Skipping key pair setup"
        return
    fi
    
    # Verify key file exists
    if [ ! -f "$key_path" ]; then
        print_error "Key file not found: $key_path"
        exit 1
    fi
    
    print_success "Key file found: $key_path"
    
    # Set correct permissions (400)
    chmod 400 "$key_path"
    print_success "Key permissions set to 400"
}

################################################################################
# STEP 3: Get EC2 Instance Information
################################################################################
get_instance_info() {
    print_header "Step 3: EC2 Instance Information"
    
    read -p "Enter your EC2 instance public IP or DNS: " instance_ip
    
    if [ -z "$instance_ip" ]; then
        print_error "Instance IP/DNS cannot be empty"
        exit 1
    fi
    
    print_success "Instance address: $instance_ip"
    
    read -p "Enter the username for the EC2 instance (default: ec2-user): " username
    username=${username:-ec2-user}
    
    print_success "Username: $username"
}

################################################################################
# STEP 4: Connect to EC2 Instance
################################################################################
connect_to_ec2() {
    print_header "Step 4: Connecting to EC2 Instance"
    
    if [ -z "$key_path" ]; then
        print_info "Attempting connection without key file..."
        ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null "$username@$instance_ip"
    else
        print_info "Connecting to EC2 instance..."
        ssh -i "$key_path" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null "$username@$instance_ip"
    fi
}

################################################################################
# ALTERNATIVE: Direct Connection Command
################################################################################
show_direct_command() {
    print_header "Alternative: Direct Connection Command"
    
    if [ -z "$key_path" ]; then
        echo "ssh $username@$instance_ip"
    else
        echo "ssh -i $key_path $username@$instance_ip"
    fi
    
    print_info "You can use the command above to connect directly in the future"
}

################################################################################
# STEP 5: Verify Connection
################################################################################
verify_connection() {
    print_header "Step 5: Verifying Connection"
    
    if [ -z "$key_path" ]; then
        if timeout 5 ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=5 "$username@$instance_ip" "echo 'Connection successful'" &>/dev/null; then
            print_success "Connection verified!"
            return 0
        fi
    else
        if timeout 5 ssh -i "$key_path" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=5 "$username@$instance_ip" "echo 'Connection successful'" &>/dev/null; then
            print_success "Connection verified!"
            return 0
        fi
    fi
    
    print_error "Could not verify connection"
    return 1
}

################################################################################
# TROUBLESHOOTING SECTION
################################################################################
show_troubleshooting() {
    print_header "Troubleshooting Guide"
    
    cat << 'EOF'
Common Connection Issues:

1. Permission Denied (publickey)
   - Ensure your .pem file has correct permissions: chmod 400 key.pem
   - Verify you're using the correct key file
   - Check that the username is correct for your AMI

2. Connection Timed Out
   - Verify the instance is running
   - Check security group allows SSH (port 22)
   - Ensure the public IP/DNS is correct
   - Check your firewall/network settings

3. Host Key Verification Failed
   - Remove the host from known_hosts: ssh-keygen -R <instance-ip>
   - Or use: ssh -o StrictHostKeyChecking=no ...

4. No Such File or Directory
   - Ensure the path to your .pem file is correct
   - Check file permissions: ls -la key.pem

For AWS CLI users:
   - List instances: aws ec2 describe-instances
   - Get instance details: aws ec2 describe-instances --instance-ids i-xxxxx
EOF
}

################################################################################
# MAIN MENU
################################################################################
show_main_menu() {
    print_header "EC2 Connection Setup"
    
    cat << 'EOF'
Options:
1. Interactive Connection Setup
2. Show Direct Connection Command
3. Show Troubleshooting Guide
4. Quick Connect (Input IP and Key Path)
5. Exit

EOF
    
    read -p "Select an option (1-5): " option
    
    case $option in
        1)
            validate_prerequisites
            setup_key_pair
            get_instance_info
            show_direct_command
            read -p "Proceed with connection? (y/n): " confirm
            if [[ $confirm == "y" ]]; then
                connect_to_ec2
            fi
            ;;
        2)
            get_instance_info
            show_direct_command
            ;;
        3)
            show_troubleshooting
            ;;
        4)
            read -p "Enter EC2 instance IP/DNS: " instance_ip
            read -p "Enter path to .pem key file: " key_path
            read -p "Enter username (default: ec2-user): " username
            username=${username:-ec2-user}
            
            if [ -f "$key_path" ]; then
                chmod 400 "$key_path"
                ssh -i "$key_path" -o StrictHostKeyChecking=no "$username@$instance_ip"
            else
                print_error "Key file not found"
            fi
            ;;
        5)
            print_success "Exiting..."
            exit 0
            ;;
        *)
            print_error "Invalid option"
            show_main_menu
            ;;
    esac
}

################################################################################
# MAIN EXECUTION
################################################################################
main() {
    clear
    show_main_menu
}

# Run main function if script is executed directly
if [ "${BASH_SOURCE[0]}" == "${0}" ]; then
    main
fi
