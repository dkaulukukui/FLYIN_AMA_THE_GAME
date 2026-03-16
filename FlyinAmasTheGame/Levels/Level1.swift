import CoreGraphics

enum Level1 {
    static let buoyTurn = LevelData(
        name: "The Buoy Turn",
        startPosition: CGPoint(x: 0, y: -140),
        startLineY: 0,
        startHeading: 0,
        turnBuoyPosition: CGPoint(x: 0, y: GameConstants.courseLengthOneWay),
        laneWidth: GameConstants.laneWidth
    )
}
