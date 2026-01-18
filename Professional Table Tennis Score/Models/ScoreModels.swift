//
//  ScoreModels.swift
//  Professional Table Tennis Score
//
//  Data models for score tracking and video segments
//

import Foundation
import AVFoundation

public struct ScoreStamp: Identifiable {
    public let id = UUID()
    public let time: Double
    public let p1Score: Int
    public let p2Score: Int
    public let p1Sets: Int
    public let p2Sets: Int
    public let p1Serving: Bool
    
    public init(time: Double, p1Score: Int, p2Score: Int, p1Sets: Int, p2Sets: Int, p1Serving: Bool) {
        self.time = time
        self.p1Score = p1Score
        self.p2Score = p2Score
        self.p1Sets = p1Sets
        self.p2Sets = p2Sets
        self.p1Serving = p1Serving
    }
}

public struct ScoreSegment {
    public let start: CMTime
    public let end: CMTime
    public let p1: Int
    public let p2: Int
    public let p1Sets: Int
    public let p2Sets: Int
    public let p1Serving: Bool
    
    public init(start: CMTime, end: CMTime, p1: Int, p2: Int, p1Sets: Int, p2Sets: Int, p1Serving: Bool) {
        self.start = start
        self.end = end
        self.p1 = p1
        self.p2 = p2
        self.p1Sets = p1Sets
        self.p2Sets = p2Sets
        self.p1Serving = p1Serving
    }
}

public struct ScoreSegmentBuilder {
    public static func buildSegments(from stamps: [ScoreStamp], duration: CMTime) -> [ScoreSegment] {
        let sorted = stamps.sorted { $0.time < $1.time }
        guard !sorted.isEmpty else {
            return [ScoreSegment(start: .zero, end: duration,
                                p1: 0, p2: 0, p1Sets: 0, p2Sets: 0, p1Serving: true)]
        }
        
        var segments: [ScoreSegment] = []
        for (i, stamp) in sorted.enumerated() {
            let start = CMTime(seconds: stamp.time, preferredTimescale: 600)
            let end = (i + 1 < sorted.count)
                ? CMTime(seconds: sorted[i+1].time, preferredTimescale: 600)
                : duration
            
            segments.append(ScoreSegment(
                start: start, end: end,
                p1: stamp.p1Score, p2: stamp.p2Score,
                p1Sets: stamp.p1Sets, p2Sets: stamp.p2Sets,
                p1Serving: stamp.p1Serving
            ))
        }
        return segments
    }
}