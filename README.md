## SmartWallet-STM32
A bare-metal smart wallet system for the blind built entirely using **ARM assembly** on an STM32 microcontroller. It manages banknotes with audio feedback, state-based operations, and a digital security lock.

## HW Video (In Arabic)
- [Watch the HW Demo Video](https://youtu.be/U0H2qD0YiRI)


## Overview
This software and hardware project is capable of:

* Banknote Management: Store, retrieve, and track physical currency notes.
* Balance Tracking: Maintain total balance and frequency count for each denomination.
* Audio Feedback: MP3 audio playback for user interactions and confirmations.
* Color Sensing: Detect banknote denominations using an I2C color sensor.
* Keypad Input: 4x4 matrix keypad for user commands.
* Security: Password protection with a changeable PIN.
* Motor Control: Motors for note dispensing.

## Peripherals

| Component | Protocol | Purpose |
|---|---|---|
| Color Sensor | I2C | Detect banknote color and denomination |
| MP3 Player | UART1 | Audio playback for user feedback |
| Keypad (4x4) | GPIO | User input (0-9, A, B, C, D, *, #) |
| Motors | GPIO/PWM | Banknote dispensing mechanism |

## Project Structure
```
SmartWallet_STM32/
├── src/
│   ├── main.s                      # Main entry point and hardware initialization
│   ├── Wallet.s                    # Wallet state and balance management
│   ├── Wallet_States.s             # State machine handler (Main, Input, Output, etc.)
│   ├── I2C_Driver.s                # I2C communication driver
│   ├── Mp3.s                       # MP3 player control
│   ├── MP3_Audio_Files.s           # Audio file constants and mappings
│   ├── Keypad_Driver.s             # 4x4 keypad scanning
│   ├── Color.s                     # Color sensor reading
│   ├── Motors.s                    # Motor control
│   ├── Note_Detection.s            # Banknote detection logic
│   ├── Notes_Definitions.s         # Note value and frequency definitions
│   ├── Input.s                     # Input processing
│   ├── Output.s                    # Output management
│   └── helper_functions.s          # Utility functions
└── Smart_Wallet_STM32.uvprojx     # Keil uVision project file
```
## Features

### Wallet Operations

- **Add Banknote:** Insert a note into the input stack, enter its value via the keypad, then motors moves it from the input stack to the storage stack
- **Denomination Detection:** Scan an inserted banknote via the color sensor and receive audio feedback of its value.
- **Balance Inquiry:** Check and hear the total remaining balance.
- **Security Lock:** Secures the wallet behind a password-protected layer.
- **Change Password:** Securely update the access PIN through a verified state transition.

### State Machine

* MAIN_STATE: Welcome and idle state.
* INPUT_STATE: Accept banknotes.
* OUTPUT_STATE: Dispense banknotes.
* LOCKED_STATE: Password-protected access.
* DETECTION_STATE: Identify banknote denomination via color sensor.
* CHANGE_PW_STATE: Update security PIN.

### Security

* Default Password: 1234
* Password Change: Users can update PIN through the state machine.
* Locked State: Protects wallet access from unauthorized users.

### Audio Feedback
* MP3 audio files for different operations.

## Usage
### Basic Operation Flow

* Initialization: System boots, initializes hardware, and plays startup audio.
* Main Loop: Continuously scans the keypad and handles state transitions.
* User Input:
* Press keys (0-9) to enter numbers.
   * Press * for special operations.
   * Press # for confirmation.
* State Transitions: Managed automatically based on user input and wallet state.