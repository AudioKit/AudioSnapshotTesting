# AudioSnapshotTesting

A Swift package for [SnapshotTesting](https://github.com/pointfreeco/swift-snapshot-testing) audio buffers in your iOS/macOS apps.

<!--
    This is the status area for the project.
    Add project badges (if needed) to this part of the file.
-->

## Description

AudioSnapshotTesting provides snapshot strategies for testing audio-related functionality through visual snapshots. This makes it easier to verify audio processing and manipulation in a visual, deterministic way.

## Table of contents

* [Getting started](#getting-started)
* [Usage](#usage)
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
import XCTest

class MyAudioTests: XCTestCase {
    func testAudioProcessing() {
        let buffer = // your AVAudioPCMBuffer        
        assertSnapshot(
            of: buffer,
            as: .waveform(width: 3000, height: 800)
        )    
    }
}
```

Snapshot audio tests are snapshot tested itself. Please find many examples in: [AudioSnapshotTestingTests.swift](Tests/AudioSnapshotTestingTests/AudioSnapshotTestingTests.swift)

### Features

- [x] `AVAudioPCMBuffer` waveform snapshots
- [x] `AVAudioPCMBuffer` overlayed waveform snapshots
- [x] Spectrogram
- [x] Spectra
- [x] Different waveform rendering strategies
- [x] Test against other reference implementations and with known audio files
- [ ] Documentation
- [ ] Mention JUCE
- [ ] Link blog post and talk
- [ ] review stashes
- [x] Add a link to swift snapshot testing
- [ ] Multi level comparison (first hash, then data, then image)
- [ ] Use accelerate in downsampling
- [x] Add file strategy
- [ ] Use smaller images to not bloat the size of repo
- [ ] Use sparklines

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
