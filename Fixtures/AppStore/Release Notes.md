# Building the Sync Engine

Notes from this sprint. The new engine merges edits from every device without a server round-trip.

## The merge function

```swift
struct Change: Hashable, Sendable {
    let id: UUID
    let timestamp: Date
    let text: String
}

/// Keeps the newest edit for every id — last writer wins
func merge(_ local: [Change], _ remote: [Change]) -> [Change] {
    let all = Dictionary(grouping: local + remote, by: \.id)
    return all.values
        .compactMap { $0.max(by: { $0.timestamp < $1.timestamp }) }
        .sorted { $0.timestamp < $1.timestamp }
}
```

## Running it

```bash
swift build -c release
./sync --watch ~/Notes --interval 30
```

## Config

```json
{
  "interval": 30,
  "conflicts": "newest-wins",
  "devices": ["mac", "iphone", "ipad"]
}
```

> **Tip** — press ⌘F to find anything in a long document, and ⌘] to jump to the next file.
