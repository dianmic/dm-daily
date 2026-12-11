#!/usr/bin/env swift
import AppKit
import Foundation

guard CommandLine.arguments.count >= 2 else {
    print("用法: swift set_app_icon.swift <点微logo.png路径>")
    exit(1)
}

let inputPath = CommandLine.arguments[1]
let scriptURL = URL(fileURLWithPath: CommandLine.arguments[0]).deletingLastPathComponent()
let outputURL = scriptURL
    .deletingLastPathComponent()
    .appendingPathComponent("DMDaily/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png")
let contentsURL = outputURL.deletingLastPathComponent().appendingPathComponent("Contents.json")

guard let image = NSImage(contentsOfFile: inputPath),
      let tiff = image.tiffRepresentation,
      let rep = NSBitmapImageRep(data: tiff) else {
    fputs("无法读取图片: \(inputPath)\n", stderr)
    exit(1)
}

let width = rep.pixelsWide
let height = rep.pixelsHigh
var minX = width, maxX = 0, minY = height, maxY = 0

for y in 0..<height {
    for x in 0..<width {
        if let color = rep.colorAt(x: x, y: y)?.usingColorSpace(.sRGB) {
            let isBackground = color.alphaComponent < 0.05 ||
                (color.redComponent > 0.96 && color.greenComponent > 0.96 && color.blueComponent > 0.96)
            if !isBackground {
                if x < minX { minX = x }
                if x > maxX { maxX = x }
                if y < minY { minY = y }
                if y > maxY { maxY = y }
            }
        }
    }
}

guard minX < maxX && minY < maxY else {
    fputs("未能检测到有效的 Logo 图形区域\n", stderr)
    exit(1)
}

let cropRect = CGRect(x: minX, y: minY, width: maxX - minX + 1, height: maxY - minY + 1)
guard let cgImage = rep.cgImage?.cropping(to: cropRect) else {
    fputs("裁剪 Logo 失败\n", stderr)
    exit(1)
}

let canvasSize = 1024
guard let ctx = CGContext(
    data: nil,
    width: canvasSize,
    height: canvasSize,
    bitsPerComponent: 8,
    bytesPerRow: 0,
    space: CGColorSpaceCreateDeviceRGB(),
    bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
) else {
    fputs("创建画布失败\n", stderr)
    exit(1)
}

ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
ctx.fill(CGRect(x: 0, y: 0, width: canvasSize, height: canvasSize))

let padding: CGFloat = 110
let maxTarget = CGFloat(canvasSize) - padding * 2
let scale = min(maxTarget / CGFloat(cgImage.width), maxTarget / CGFloat(cgImage.height))
let drawW = CGFloat(cgImage.width) * scale
let drawH = CGFloat(cgImage.height) * scale
let drawRect = CGRect(
    x: (CGFloat(canvasSize) - drawW) / 2,
    y: (CGFloat(canvasSize) - drawH) / 2,
    width: drawW,
    height: drawH
)

ctx.interpolationQuality = .high
ctx.draw(cgImage, in: drawRect)

guard let finalCG = ctx.makeImage() else {
    fputs("导出图标失败\n", stderr)
    exit(1)
}

let finalRep = NSBitmapImageRep(cgImage: finalCG)
guard let pngData = finalRep.representation(using: .png, properties: [:]) else {
    fputs("编码 PNG 失败\n", stderr)
    exit(1)
}

try pngData.write(to: outputURL)

let contentsJSON = """
{
  "images" : [
    {
      "filename" : "AppIcon.png",
      "idiom" : "universal",
      "platform" : "ios",
      "size" : "1024x1024"
    }
  ],
  "info" : {
    "author" : "xcode",
    "version" : 1
  }
}
"""
try contentsJSON.write(to: contentsURL, atomically: true, encoding: .utf8)
print("✅ 已生成 1024x1024 无透明通道 iOS 图标: \(outputURL.path)")
