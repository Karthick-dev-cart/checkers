# 🔴⚫ Checkers

Checkers built with Flutter, with the two rules a simplified checkers implementation usually drops: **mandatory captures** (if any capture is available, you must take it — simple moves aren't legal) and **multi-jump chains** (a piece that can capture again from its landing square must keep going, same turn).

![Flutter](https://img.shields.io/badge/-Flutter-02569B?style=flat-square&logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/-Dart-0175C2?style=flat-square&logo=dart&logoColor=white)
![Platform](https://img.shields.io/badge/platform-Windows%20%7C%20Web%20%7C%20Android%20%7C%20iOS-informational?style=flat-square)

## How the chain rule is implemented

Game state tracks a `mustContinueFrom` field alongside the board and whose turn it is. When a capturing move lands somewhere with another capture available, the turn doesn't pass — only that piece's further captures are legal next. The minimax AI needs zero special-casing for this: since a forced continuation doesn't change whose turn it is, the maximizing/minimizing side in the search naturally stays the same through an entire chain.

Verified with a constructed double-jump position (not just single captures), plus mandatory-capture-over-simple-move and man-to-king promotion.

## Getting started

```
flutter pub get
flutter run
flutter test
```
