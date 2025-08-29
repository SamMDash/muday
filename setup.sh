#!/bin/bash

# Zemen Flutter Development Setup Script
# This script sets up the development environment for optimal GitHub Copilot usage

set -e

echo "🚀 Setting up Zemen Flutter Development Environment..."
echo "=================================================="

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function to print colored output
print_status() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Check if Flutter is installed
check_flutter() {
    print_status "Checking Flutter installation..."
    if command -v flutter &> /dev/null; then
        FLUTTER_VERSION=$(flutter --version | head -n 1)
        print_success "Flutter found: $FLUTTER_VERSION"
    else
        print_error "Flutter not found! Please install Flutter first."
        print_status "Visit: https://docs.flutter.dev/get-started/install"
        exit 1
    fi
}

# Check if Dart is installed
check_dart() {
    print_status "Checking Dart installation..."
    if command -v dart &> /dev/null; then
        DART_VERSION=$(dart --version)
        print_success "Dart found: $DART_VERSION"
    else
        print_error "Dart not found! Flutter installation may be incomplete."
        exit 1
    fi
}

# Run Flutter doctor
run_flutter_doctor() {
    print_status "Running Flutter doctor..."
    flutter doctor
    echo ""
}

# Install Flutter dependencies
install_dependencies() {
    print_status "Installing Flutter dependencies..."
    flutter pub get
    print_success "Dependencies installed successfully!"
}

# Generate code with build_runner
generate_code() {
    print_status "Generating code with build_runner..."
    flutter packages pub run build_runner build --delete-conflicting-outputs
    print_success "Code generation completed!"
}

# Run code analysis
run_analysis() {
    print_status "Running code analysis..."
    flutter analyze
    if [ $? -eq 0 ]; then
        print_success "Code analysis passed!"
    else
        print_warning "Code analysis found issues. Please review and fix them."
    fi
}

# Format code
format_code() {
    print_status "Formatting code..."
    dart format lib test
    print_success "Code formatting completed!"
}

# Run tests
run_tests() {
    print_status "Running tests..."
    flutter test
    if [ $? -eq 0 ]; then
        print_success "All tests passed!"
    else
        print_warning "Some tests failed. Please review and fix them."
    fi
}

# Check for VS Code and extensions
check_vscode() {
    print_status "Checking VS Code setup..."
    if command -v code &> /dev/null; then
        print_success "VS Code found!"
        
        # Check for Flutter extension
        if code --list-extensions | grep -q "Dart-Code.flutter"; then
            print_success "Flutter extension is installed!"
        else
            print_warning "Flutter extension not found. Consider installing it."
            print_status "Run: code --install-extension Dart-Code.flutter"
        fi
        
        # Check for Copilot extension
        if code --list-extensions | grep -q "GitHub.copilot"; then
            print_success "GitHub Copilot extension is installed!"
        else
            print_warning "GitHub Copilot extension not found."
            print_status "Run: code --install-extension GitHub.copilot"
        fi
    else
        print_warning "VS Code not found. Consider installing it for the best development experience."
    fi
}

# Create local configuration files
create_local_config() {
    print_status "Creating local configuration files..."
    
    # Create .env.local if it doesn't exist
    if [ ! -f ".env.local" ]; then
        cat > .env.local << EOF
# Local development environment variables
# Copy this file and rename to .env, then update with your values

# Firebase Configuration (optional for local development)
# FIREBASE_API_KEY=your_api_key_here
# FIREBASE_PROJECT_ID=your_project_id_here

# Development flags
DEBUG_MODE=true
ENABLE_LOGGING=true

# API Configuration
# API_BASE_URL=http://localhost:3000/api
EOF
        print_success "Created .env.local template"
        print_status "Update .env.local with your local configuration"
    fi
}

# Display helpful information
display_help() {
    echo ""
    echo "🎉 Setup Complete!"
    echo "=================="
    echo ""
    echo "📋 Next Steps:"
    echo "1. Update .env.local with your configuration"
    echo "2. Set up Firebase (if using authentication features)"
    echo "3. Open the project in VS Code: code ."
    echo "4. Install recommended extensions from .vscode/extensions.json"
    echo ""
    echo "🚀 Development Commands:"
    echo "• flutter run                     - Run the app"
    echo "• flutter run -d chrome          - Run on web"
    echo "• flutter test                   - Run tests"
    echo "• flutter analyze               - Analyze code"
    echo "• dart format lib test          - Format code"
    echo ""
    echo "🤖 GitHub Copilot Tips:"
    echo "• Keep .copilot-instructions.md open for context"
    echo "• Use descriptive comments for better suggestions"
    echo "• Follow existing patterns in the codebase"
    echo "• Use Copilot Chat for architecture questions"
    echo ""
    echo "📚 Documentation:"
    echo "• README.md           - Project overview"
    echo "• DEVELOPMENT.md      - Development guide"
    echo "• CONTRIBUTING.md     - Contribution guide"
    echo "• .copilot-instructions.md - AI context"
    echo ""
}

# Main execution
main() {
    check_flutter
    check_dart
    run_flutter_doctor
    install_dependencies
    generate_code
    format_code
    run_analysis
    run_tests
    check_vscode
    create_local_config
    display_help
}

# Run main function
main

print_success "Development environment setup completed successfully! 🎉"