# AudioSnapshotTesting

A lightweight Swift package for snapshot testing audio buffers in your iOS/macOS apps with visual representations.

[![Tests](https://github.com/infinum/AudioSnapshotTesting/actions/workflows/tests.yml/badge.svg)](https://github.com/infinum/AudioSnapshotTesting/actions/workflows/tests.yml)

## Description

AudioSnapshotTesting is a standalone snapshot testing library (no external dependencies) that works with Swift Testing framework. It provides strategies for waveform, spectrum, and spectrogram visualization, making it easy to verify audio processing and manipulation through deterministic snapshot comparisons. Snapshots are stored as lossless ALAC-encoded audio files with optional PNG visualizations for failure analysis.

## Table of contents

* [Getting started](#getting-started)
* [Usage](#usage)
* [Audio framework integration](#audio-framework-integration)
* [Contributing](#contributing)
* [License](#license)
* [Credits](#credits)


## Getting started

Add AudioSnapshotTesting as a dependency in your `Package.swift` file:

```swift
dependencies: [
    .package(url: "https://github.com/infinum/AudioSnapshotTesting.git", from: "0.1.0")
]
```

## Usage

### Basic Snapshot Test

```swift
import AudioSnapshotTesting
import Testing

@Test
func testAudioProcessing() async {
    let buffer = // your AVAudioPCMBuffer
    await assertAudioSnapshot(of: buffer, named: "my-audio")
}
```

### With Visualization Strategy

```swift
@Test(.audioSnapshot(strategy: .waveform(width: 3000, height: 800)))
func testWithVisualization() async {
    let buffer = // your AVAudioPCMBuffer
    await assertAudioSnapshot(of: buffer, named: "waveform")
}
```

### Recording Mode

```swift
@Test(.audioSnapshot(record: true))
func testRecording() async {
    let buffer = // your AVAudioPCMBuffer
    await assertAudioSnapshot(of: buffer, named: "recording")
}
```

### Multiple Buffers (Overlay)

```swift
@Test(.audioSnapshot(strategy: .waveform(width: 1000, height: 300)))
func testOverlay() async {
    let buffer1 = // first AVAudioPCMBuffer
    let buffer2 = // second AVAudioPCMBuffer
    await assertAudioSnapshot(of: (buffer1, buffer2), named: "overlay")
}
```

More examples can be found in: [AudioSnapshotTestingTests.swift](Tests/AudioSnapshotTestingTests/AudioSnapshotTestingTests.swift)

### Requirements

- iOS 16+ / macOS 13+ (for full visualization support)
- Swift 6.2+ (for Swift Testing `Attachment` API)
- No external dependencies

### Snapshot Format

Snapshots are stored in `__AudioSnapshots__/` directory (adjacent to test files) as ALAC-encoded CAF files:
- Single buffer: `__AudioSnapshots__/{TestFile}/snapshot-name.caf`
- Multiple buffers: `__AudioSnapshots__/{TestFile}/snapshot-name.1.caf`, `snapshot-name.2.caf`, etc.

### Features

- [x] **Swift Testing integration** - Works with Swift Testing framework via `AudioSnapshotTrait`
- [x] **Waveform snapshots** - Visualize `AVAudioPCMBuffer` as waveforms
- [x] **Multiple buffer overlays** - Compare and overlay multiple buffers with different colors
- [x] **Spectrogram visualization** - Time-frequency representation of audio
- [x] **Spectrum visualization** - Frequency domain analysis
- [x] **ALAC compression** - Snapshots stored as lossless ALAC-encoded CAF files 
- [x] **Configurable bit depth** - 16-bit (default) or 32-bit ALAC encoding
- [x] **Auto-recording** - Missing snapshots are automatically recorded (test still fails to prevent CI passing)
- [x] **Visualization on failure** - Optional PNG visualizations generated on comparison failures
- [x] **macOS auto-open** - Optional automatic opening of visualizations in Preview

## Audio Framework Integration

AudioSnapshotTesting can be used with any testing framework or audio library that can output `AVAudioPCMBuffer`.
### AudioKit (Offline Rendering)

```swift
import AudioSnapshotTesting
import AudioKit
import Testing

@Test(.audioSnapshot(strategy: .waveform(width: 3000, height: 800)))
func testAudioKitOfflineRendering() async throws {
    var oscillator = Oscillator(frequency: 440)
    var engine = AudioEngine()
    engine.output = oscillator

    var data = try engine.startTest(totalDuration: 5)
    data.append(engine.render(duration: 5)

    await assertAudioSnapshot(of: data, named: "audiokit-sine-440hz")
}
```

## Contributing

We believe that the community can help us improve and build better a product.
Please refer to our [contributing guide](CONTRIBUTING.md) to learn about the types of contributions we accept and the process for submitting them.

To ensure that our community remains respectful and professional, we defined a [code of conduct](CODE_OF_CONDUCT.md) <!-- and [coding standards](<link>) --> that we expect all contributors to follow.

We appreciate your interest and look forward to your contributions.

## License

```text
Copyright 2024 Infinum

Licensed under the Apache License, Version 2.0 (the "License");
you may not use this file except in compliance with the License.
You may obtain a copy of the License at

    http://www.apache.org/licenses/LICENSE-2.0

Unless required by applicable law or agreed to in writing, software
distributed under the License is distributed on an "AS IS" BASIS,
WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
See the License for the specific language governing permissions and
limitations under the License.
```

## Credits

Maintained and sponsored by [Infinum](https://infinum.com).

<div align="center">
    <a href='https://infinum.com'>
    <picture>
        <source srcset="https://assets.infinum.com/brand/logo/static/white.svg" media="(prefers-color-scheme: dark)">
        <img src="https://assets.infinum.com/brand/logo/static/default.svg">
    </picture>
    </a>
</div>
