import CoreGraphics
import Metal
import simd

/// The shape of a turning leaf: a flexible sheet held at the spine.
///
/// Lengths are in points, x runs from the spine (positive to the right), y from the bottom of the
/// page and z towards the reader.
struct LeafShape {
    var pageSize: CGSize
    /// 0 lies on the left page, 1 on the right page.
    var progress: Double
    /// Which way it is being turned: 1 towards the right (forward), -1 towards the left.
    var direction: Double
    /// Lets the top (positive) or bottom (negative) corner run ahead, as when pulled by a corner.
    var twist: Double

    static let columns = 72
    static let rows = 20
    private static let bend = 0.42

    /// Angle of the sheet at distance `s` (0 spine, 1 free edge) and height `v` (0 bottom, 1 top).
    /// The free edge runs ahead of the spine, which is what makes the sheet arch.
    private func angle(_ s: Double, _ v: Double) -> Double {
        let lift = sin(.pi * progress) * direction
        let turned = progress + lift * (Self.bend * (pow(s, 1.3) - 0.35) + twist * (v - 0.5) * s)
        return .pi * (1 - max(0, min(1, turned)))
    }

    /// Points along one horizontal cut through the sheet.
    func profile(v: Double, columns: Int = LeafShape.columns) -> [(x: Double, z: Double, angle: Double)] {
        let step = Double(pageSize.width) / Double(columns)
        var x = 0.0, z = 0.0
        var points = [(x: 0.0, z: 0.0, angle: angle(0, v))]
        for column in 1...columns {
            let middle = angle((Double(column) - 0.5) / Double(columns), v)
            x += cos(middle) * step
            z += sin(middle) * step
            points.append((x, z, angle(Double(column) / Double(columns), v)))
        }
        return points
    }

    /// Progress at which the point grabbed at distance `s` sits at `x`, so the sheet follows the pointer.
    static func progress(pointAt s: Double, toReach x: Double, pageSize: CGSize, direction: Double) -> Double {
        var low = 0.0, high = 1.0
        for _ in 0..<18 {
            let middle = (low + high) / 2
            let profile = LeafShape(pageSize: pageSize, progress: middle, direction: direction, twist: 0).profile(v: 0.5, columns: 24)
            if profile[Int((s * 24).rounded())].x < x { low = middle } else { high = middle }
        }
        return (low + high) / 2
    }
}

/// Draws the turning leaf and its shadow with Metal, on a transparent background.
final class PageCurlRenderer {
    struct Scene {
        var leaf: LeafShape
        /// The drawn area, in the same coordinates as the leaf.
        var viewport: CGRect
        /// The part of the book the shadow may fall on.
        var book: CGRect
        var spineShade: Double
        var opacity: Double
    }

    let device: MTLDevice
    private let queue: MTLCommandQueue
    private let leafPipeline: MTLRenderPipelineState
    private let shadowPipeline: MTLRenderPipelineState
    private let depthState: MTLDepthStencilState
    private let sampler: MTLSamplerState
    private let indices: MTLBuffer
    private let indexCount: Int
    private var colorTarget: MTLTexture?
    private var depthTarget: MTLTexture?
    private var front: MTLTexture?
    private var back: MTLTexture?

    private struct Vertex {
        var position: SIMD4<Float> // x, y, z, angle
        var place: SIMD4<Float>    // distance from spine, height; both 0...1
    }

    private struct Uniforms {
        var viewport: SIMD4<Float>
        var camera: SIMD4<Float>  // centre x, centre y, distance, opacity
        var spine: SIMD4<Float>   // shade, half width
        var book: SIMD4<Float>
        var reach: SIMD4<Float>   // leaf's left and right end at the bottom, then at the top
        var shadow: SIMD4<Float>  // softness, strength
    }

    init?() {
        guard let device = MTLCreateSystemDefaultDevice(), let queue = device.makeCommandQueue() else { return nil }
        self.device = device
        self.queue = queue
        do {
            let library = try device.makeLibrary(source: Self.shaders, options: nil)
            func pipeline(_ vertex: String, _ fragment: String) throws -> MTLRenderPipelineState {
                let descriptor = MTLRenderPipelineDescriptor()
                descriptor.vertexFunction = library.makeFunction(name: vertex)
                descriptor.fragmentFunction = library.makeFunction(name: fragment)
                descriptor.rasterSampleCount = 4
                descriptor.depthAttachmentPixelFormat = .depth32Float
                let color = descriptor.colorAttachments[0]!
                color.pixelFormat = .bgra8Unorm
                color.isBlendingEnabled = true
                color.sourceRGBBlendFactor = .one
                color.sourceAlphaBlendFactor = .one
                color.destinationRGBBlendFactor = .oneMinusSourceAlpha
                color.destinationAlphaBlendFactor = .oneMinusSourceAlpha
                return try device.makeRenderPipelineState(descriptor: descriptor)
            }
            leafPipeline = try pipeline("leafVertex", "leafFragment")
            shadowPipeline = try pipeline("shadowVertex", "shadowFragment")
        } catch {
            NSLog("Page turn drawing is unavailable: \(error)")
            return nil
        }

        let depth = MTLDepthStencilDescriptor()
        depth.depthCompareFunction = .lessEqual
        depth.isDepthWriteEnabled = true
        let sampling = MTLSamplerDescriptor()
        sampling.minFilter = .linear
        sampling.magFilter = .linear
        sampling.mipFilter = .linear
        sampling.maxAnisotropy = 8

        var list: [UInt16] = []
        let across = LeafShape.columns + 1
        for row in 0..<LeafShape.rows {
            for column in 0..<LeafShape.columns {
                let a = UInt16(row * across + column), b = a + 1, c = a + UInt16(across), d = c + 1
                list += [a, b, c, b, d, c]
            }
        }
        indexCount = list.count
        guard let depthState = device.makeDepthStencilState(descriptor: depth),
              let sampler = device.makeSamplerState(descriptor: sampling),
              let indices = device.makeBuffer(bytes: list, length: list.count * 2) else { return nil }
        self.depthState = depthState
        self.sampler = sampler
        self.indices = indices
    }

    /// `front` faces up while the leaf lies on the left, `back` while it lies on the right.
    /// A missing image is drawn as blank paper.
    func setFaces(front: CGImage?, back: CGImage?, paper: CGColor) {
        self.front = texture(front, paper: paper)
        self.back = texture(back, paper: paper)
    }

    func releaseFaces() {
        front = nil
        back = nil
        colorTarget = nil
        depthTarget = nil
    }

    private func texture(_ image: CGImage?, paper: CGColor) -> MTLTexture? {
        let limit = 2400.0
        let scale = image.map { min(1, limit / Double(max($0.width, $0.height))) } ?? 1
        let width = image.map { Int(Double($0.width) * scale) } ?? 4
        let height = image.map { Int(Double($0.height) * scale) } ?? 4
        guard let context = CGContext(
            data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
            space: CGColorSpace(name: CGColorSpace.sRGB)!,
            bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue
        ) else { return nil }
        let rect = CGRect(x: 0, y: 0, width: width, height: height)
        context.setFillColor(paper)
        context.fill(rect)
        if let image { context.draw(image, in: rect) }

        let descriptor = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .bgra8Unorm, width: width, height: height, mipmapped: true)
        guard let bytes = context.data, let texture = device.makeTexture(descriptor: descriptor) else { return nil }
        texture.replace(region: MTLRegionMake2D(0, 0, width, height), mipmapLevel: 0, withBytes: bytes, bytesPerRow: width * 4)
        if let commands = queue.makeCommandBuffer(), let blit = commands.makeBlitCommandEncoder() {
            blit.generateMipmaps(for: texture)
            blit.endEncoding()
            commands.commit()
        }
        return texture
    }

    /// Draws into `target` and returns the commands, not yet committed.
    func draw(_ scene: Scene, into target: MTLTexture) -> MTLCommandBuffer? {
        guard let front, let back, prepareTargets(width: target.width, height: target.height),
              let commands = queue.makeCommandBuffer() else { return nil }

        let size = scene.leaf.pageSize
        var vertices: [Vertex] = []
        vertices.reserveCapacity((LeafShape.rows + 1) * (LeafShape.columns + 1))
        var reach = SIMD4<Float>(repeating: 0)
        var height = 0.0
        for row in 0...LeafShape.rows {
            let v = Double(row) / Double(LeafShape.rows)
            let profile = scene.leaf.profile(v: v)
            for (column, point) in profile.enumerated() {
                vertices.append(Vertex(
                    position: SIMD4(Float(point.x), Float(v * size.height), Float(point.z), Float(point.angle)),
                    place: SIMD4(Float(column) / Float(LeafShape.columns), Float(v), 0, 0)
                ))
                height = max(height, point.z)
            }
            if row == 0 || row == LeafShape.rows {
                let xs = profile.map(\.x)
                let ends = SIMD2(Float(xs.min()!), Float(xs.max()!))
                if row == 0 { reach.lowHalf = ends } else { reach.highHalf = ends }
            }
        }

        let width = Double(size.width), lifted = min(1, height / (width * 0.35))
        var uniforms = Uniforms(
            viewport: SIMD4(scene.viewport),
            camera: SIMD4(Float(scene.book.midX), Float(scene.book.midY), Float(size.height * 4.5), Float(scene.opacity)),
            spine: SIMD4(Float(scene.spineShade), 18, 0, 0),
            book: SIMD4(scene.book),
            reach: reach,
            shadow: SIMD4(Float(width * 0.03 + height * 0.45), Float(0.34 * lifted), 0, 0)
        )

        let pass = MTLRenderPassDescriptor()
        pass.colorAttachments[0].texture = colorTarget
        pass.colorAttachments[0].resolveTexture = target
        pass.colorAttachments[0].loadAction = .clear
        pass.colorAttachments[0].storeAction = .multisampleResolve
        pass.colorAttachments[0].clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 0)
        pass.depthAttachment.texture = depthTarget
        pass.depthAttachment.loadAction = .clear
        pass.depthAttachment.storeAction = .dontCare
        pass.depthAttachment.clearDepth = 1
        guard let encoder = commands.makeRenderCommandEncoder(descriptor: pass),
              let buffer = device.makeBuffer(bytes: vertices, length: vertices.count * MemoryLayout<Vertex>.stride) else { return nil }

        encoder.setVertexBytes(&uniforms, length: MemoryLayout<Uniforms>.stride, index: 1)
        encoder.setFragmentBytes(&uniforms, length: MemoryLayout<Uniforms>.stride, index: 1)
        encoder.setRenderPipelineState(shadowPipeline)
        encoder.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4)

        encoder.setRenderPipelineState(leafPipeline)
        encoder.setDepthStencilState(depthState)
        encoder.setVertexBuffer(buffer, offset: 0, index: 0)
        encoder.setFragmentTexture(front, index: 0)
        encoder.setFragmentTexture(back, index: 1)
        encoder.setFragmentSamplerState(sampler, index: 0)
        encoder.drawIndexedPrimitives(type: .triangle, indexCount: indexCount, indexType: .uint16, indexBuffer: indices, indexBufferOffset: 0)
        encoder.endEncoding()
        return commands
    }

    private func prepareTargets(width: Int, height: Int) -> Bool {
        if colorTarget?.width == width, colorTarget?.height == height { return true }
        func make(_ format: MTLPixelFormat) -> MTLTexture? {
            let descriptor = MTLTextureDescriptor()
            descriptor.textureType = .type2DMultisample
            descriptor.sampleCount = 4
            descriptor.pixelFormat = format
            descriptor.width = width
            descriptor.height = height
            descriptor.usage = .renderTarget
            descriptor.storageMode = device.supportsFamily(.apple1) ? .memoryless : .private
            return device.makeTexture(descriptor: descriptor)
        }
        colorTarget = make(.bgra8Unorm)
        depthTarget = make(.depth32Float)
        return colorTarget != nil && depthTarget != nil
    }

    // Compiled when the app starts, so building needs only the command line tools.
    private static let shaders = """
    #include <metal_stdlib>
    using namespace metal;

    struct Vertex { float4 position; float4 place; };
    struct Uniforms { float4 viewport, camera, spine, book, reach, shadow; };

    // Perspective that leaves anything lying flat (z = 0) exactly where it is.
    static float4 project(float3 p, constant Uniforms &u) {
        float w = max(0.05, 1.0 - p.z / u.camera.z);
        float2 q = u.camera.xy * w + (p.xy - u.camera.xy);
        float2 clip = (q - u.viewport.xy * w) / u.viewport.zw * 2.0 - w;
        return float4(clip, (0.5 - 0.4 * p.z / u.camera.z) * w, w);
    }

    static float spineTone(float x, constant Uniforms &u) {
        return 1.0 - u.spine.x * saturate(1.0 - abs(x) / u.spine.y);
    }

    struct LeafPoint { float4 clip [[position]]; float4 position; float2 place; };

    vertex LeafPoint leafVertex(uint i [[vertex_id]], const device Vertex *vertices [[buffer(0)]], constant Uniforms &u [[buffer(1)]]) {
        LeafPoint out;
        out.position = vertices[i].position;
        out.place = vertices[i].place.xy;
        out.clip = project(out.position.xyz, u);
        return out;
    }

    fragment float4 leafFragment(LeafPoint in [[stage_in]], constant Uniforms &u [[buffer(1)]],
                                 texture2d<float> front [[texture(0)]], texture2d<float> back [[texture(1)]], sampler s [[sampler(0)]]) {
        float a = in.position.w;
        float3 normal = float3(-sin(a), 0, cos(a));
        float3 toEye = float3(u.camera.xy, u.camera.z) - in.position.xyz;
        bool showsBack = dot(normal, toEye) > 0;
        float2 uv = float2(showsBack ? in.place.x : 1.0 - in.place.x, 1.0 - in.place.y);
        float3 color = showsBack ? back.sample(s, uv, bias(-0.5)).rgb : front.sample(s, uv, bias(-0.5)).rgb;

        float3 light = normalize(float3(-0.30, 0.0, 1.0));
        float facing = abs(dot(normal, light)) / light.z;
        float tone = mix(0.58, 1.0, saturate(facing));
        color *= tone * spineTone(in.position.x, u);
        return float4(color, 1.0) * u.camera.w;
    }

    struct ShadowPoint { float4 clip [[position]]; float2 place; };

    vertex ShadowPoint shadowVertex(uint i [[vertex_id]], constant Uniforms &u [[buffer(1)]]) {
        float2 corner = float2(i & 1, i >> 1);
        ShadowPoint out;
        out.place = u.book.xy + corner * u.book.zw;
        out.clip = project(float3(out.place, 0), u);
        out.clip.z = 0.99;
        return out;
    }

    fragment float4 shadowFragment(ShadowPoint in [[stage_in]], constant Uniforms &u [[buffer(1)]]) {
        float2 reach = mix(u.reach.xy, u.reach.zw, saturate((in.place.y - u.book.y) / u.book.w));
        float outside = max(max(reach.x - in.place.x, in.place.x - reach.y), 0.0) / u.shadow.x;
        return float4(0, 0, 0, u.shadow.y * exp(-outside * outside) * u.camera.w);
    }
    """
}

private extension SIMD4 where Scalar == Float {
    init(_ rect: CGRect) {
        self.init(Float(rect.minX), Float(rect.minY), Float(rect.width), Float(rect.height))
    }
}
