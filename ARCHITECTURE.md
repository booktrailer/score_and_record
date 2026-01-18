# Professional Table Tennis Score App - Architecture Documentation

## Overview

Professional Table Tennis Score is a SwiftUI-based iOS application that provides real-time table tennis scoring with integrated video recording capabilities. The app captures game footage while overlaying live score information, then processes the video to create a final output with synchronized score overlays.

## Core Architecture

### Application Structure
```
Professional Table Tennis Score App
├── Main App (Professional_Table_Tennis_ScoreApp.swift)
├── Content View (ContentView.swift) - Single file containing all components
│   ├── Permission Management
│   ├── File Management Helpers
│   ├── Game Logic & Scoring
│   ├── Data Models
│   ├── UI Views (Scoreboard, Results, Overlays)
│   ├── Camera & Recording
│   └── Video Processing & Export
```

### Tab-Based Navigation
The app uses a SwiftUI TabView with 3 main screens:
1. **Game Results** (Tab 0) - View completed set scores and reset functionality
2. **Scoreboard** (Tab 1) - Main scoring interface (default tab)
3. **Video Recorder** (Tab 2) - Camera view with recording controls

## Key Components

### 1. Permission Management (`PermissionManager`)
**Location**: ContentView.swift:17-101

Handles all necessary iOS permissions:
- **Camera Access** - Required for video recording
- **Microphone Access** - Required for audio recording  
- **Photo Library Access** - Required to save processed videos

**Key Features**:
- Async permission requests on app launch
- Consolidated permission status tracking
- User-friendly alerts with settings redirect
- One-time permission request flow

### 2. Game Logic & Scoring System
**Location**: ContentView.swift:145-160

**Scoring Rules Implementation**:
- **Win Condition**: First to 11 points with 2-point margin
- **Serving Rules**: 
  - Normal play: Service alternates every 2 points
  - Deuce (10-10): Service alternates every point
- **Set Management**: Winner determination and set progression
- **Server Calculation**: Dynamic serving indicator based on current score

**Core Functions**:
```swift
func checkWinner(player1score: Int, player2score: Int) -> Int
func calculateCurrentServer(player1score: Int, player2score: Int, gameStartingServer: Int) -> Bool
```

### 3. Data Models
**Location**: ContentView.swift:163-198

**ScoreStamp**: Records score changes during video recording
```swift
struct ScoreStamp {
    let time: Double        // Time since recording started
    let p1Score: Int       // Player 1 current score
    let p2Score: Int       // Player 2 current score  
    let p1Sets: Int        // Player 1 sets won
    let p2Sets: Int        // Player 2 sets won
    let p1Serving: Bool    // Whether Player 1 is serving
}
```

**ScoreSegment**: Video timeline segments with score state
```swift
struct ScoreSegment {
    let start: CMTime      // Segment start time
    let end: CMTime        // Segment end time
    let p1, p2, p1Sets, p2Sets: Int
    let p1Serving: Bool
}
```

### 4. User Interface Components

#### Scoreboard View (`ScoreboardView`)
**Location**: ContentView.swift:201-403

**Features**:
- Large, touch-friendly score buttons
- Set score display with visual indicators
- Player name editing capabilities
- Serving indicator dots
- Score increment/decrement controls
- Set completion confirmation dialog
- Recording status indicator

**Responsive Design**:
- iPad-optimized layouts with 1.2x scaling
- Dynamic font sizing based on device dimensions
- Landscape-oriented interface

#### Game Results View (`GameResults`)
**Location**: ContentView.swift:405-518

**Features**:
- Historical set scores display
- Winner highlighting per set
- Complete game reset functionality
- Recording status indicator

#### Video Recorder View (`VideoRecorderView`)
**Location**: ContentView.swift:806-853

**Features**:
- Full-screen camera preview
- Live score overlay during recording
- Large recording button (70x70 points)
- Visual recording state indicators
- "Saving to Photos" overlay with progress indicator
- Disabled controls during save process

### 5. Camera & Recording System (`CameraModel`)
**Location**: ContentView.swift:601-764

**Core Responsibilities**:
- AVCaptureSession management
- Video/audio input configuration
- Recording state management
- Score timestamp logging
- Photo library integration

**Recording Flow**:
1. **Setup**: Configure camera session with back camera + microphone
2. **Start Recording**: Create temporary file, enable screen lock prevention
3. **Score Logging**: Capture score changes with timestamps during recording
4. **Stop Recording**: Trigger video processing pipeline
5. **Save**: Store final processed video to Photos app

**Key Features**:
- Landscape orientation optimization
- Temporary file management in app-specific directory
- Background recording capability
- Error handling and user feedback

### 6. Video Processing System (`VideoExporter`)
**Location**: ContentView.swift:881-1071

**Processing Pipeline**:
1. **Asset Loading**: Load raw video file and analyze tracks
2. **Composition Creation**: Create new composition with video + audio
3. **Segment Building**: Convert score timestamps into time segments
4. **Overlay Generation**: Render SwiftUI scoreboard views as CGImages
5. **Layer Composition**: Apply overlays to video with Core Animation
6. **Export**: Generate final MP4 with burned-in overlays
7. **Cleanup**: Remove temporary files

**Technical Implementation**:
- **Export Quality**: `AVAssetExportPresetHighestQuality`
- **Overlay Size**: 3x base size (1440x540) for high-resolution output
- **Frame Rate**: 30fps composition
- **Positioning**: Overlay positioned at (-500, -190) offset
- **Timeout**: 5-minute maximum export time
- **Background Processing**: Supports app backgrounding during export

**Error Handling**:
- Export timeout protection
- File coordination for safe cleanup
- Background task management
- User feedback for all failure scenarios

### 7. File Management System
**Location**: ContentView.swift:104-141

**Temporary File Strategy**:
- App-specific temp directory: `~/tmp/TableTennisScore/`
- UUID-based file naming to prevent collisions
- Automatic cleanup of files > 24 hours old (on app launch)
- Safe file deletion with coordination

**Functions**:
```swift
func getAppTempDirectory() -> URL
func clearTempDirectoryContents()
```

### 8. Overlay System

#### Live Recording Overlay (`ScoreOverlayView`)
**Location**: ContentView.swift:521-559

**Features**:
- Compact overlay for recording view
- Player names, sets, and current scores
- Visual serving indicator (yellow dot)
- Semi-transparent background
- Optimized for live camera preview

#### Export Overlay (`ExportScoreboardView`) 
**Location**: ContentView.swift:562-598

**Features**:
- Larger text and spacing for video export
- Higher resolution rendering (3x scale)
- Identical information layout to live overlay
- Optimized for final video output

## Data Flow Architecture

### Score Change Propagation
```
User Interaction (ScoreboardView) 
    ↓
State Change (@State variables in ContentView)
    ↓
Camera Model Update (.onChange modifiers)
    ↓
Score Timestamp Logging (if recording)
    ↓
Live Overlay Update (CameraPreview)
```

### Video Recording & Processing Flow
```
User Presses Record
    ↓
CameraModel.toggleRecording()
    ↓
AVCaptureMovieFileOutput starts recording
    ↓ 
Score changes logged as ScoreStamps
    ↓
User Stops Recording
    ↓
fileOutput callback triggered
    ↓
VideoExporter.exportWithOverlay()
    ↓
Raw video + score stamps processed
    ↓
Final video saved to Photos
    ↓
Temporary files cleaned up
```

### Permission Flow
```
App Launch
    ↓
PermissionManager.checkAndRequestAllPermissions()
    ↓
Camera + Microphone + Photo Library requests
    ↓
Permission status updates
    ↓
User feedback via alerts if denied
```

## Technical Specifications

### Dependencies
- **SwiftUI**: UI framework
- **AVFoundation**: Camera and video processing
- **Photos**: Photo library integration
- **UIKit**: Integration points for camera preview

### Device Support
- **iOS**: 16+ required
- **Swift**: Version 5
- **Orientation**: Landscape optimized
- **Device Types**: iPhone and iPad with responsive scaling

### Performance Considerations
- **Background Processing**: Video export continues when app is backgrounded
- **Memory Management**: Temporary files automatically cleaned up
- **Resource Usage**: Prevents device sleep during recording
- **Error Recovery**: Robust error handling throughout pipeline

### File Formats
- **Recording**: .mov (raw capture)
- **Export**: .mp4 (final processed video)
- **Quality**: Highest available export quality

## Security & Privacy

### Permissions
- Explicit user consent required for all media access
- Clear messaging about permission requirements
- Graceful degradation when permissions denied

### Data Handling
- No network communication
- All processing performed locally
- Temporary files secured in app sandbox
- User controls final video destination

## Future Extension Points

The architecture supports several potential enhancements:

1. **Modular Components**: Separate files could be created for each major component
2. **Custom Camera Controls**: Additional recording settings and manual controls
3. **Advanced Analytics**: Game statistics and performance tracking
4. **Multiple Camera Angles**: Support for multiple simultaneous recordings
5. **Cloud Integration**: Backup and sharing capabilities
6. **Tournament Mode**: Multi-game tournament bracket support

## Error Handling Strategy

The app implements comprehensive error handling at multiple levels:

- **Permission Errors**: User-friendly alerts with settings navigation
- **Recording Errors**: Automatic cleanup and user notification
- **Export Errors**: Timeout protection and progress feedback
- **File System Errors**: Safe file operations with fallback cleanup
- **Resource Errors**: Memory and background task management

This architecture provides a solid foundation for a professional table tennis scoring and recording application while maintaining code organization and extensibility.