import OpenGLES
import UIKit

/// Shows the frames that the engine draws with OpenGL ES.
final class FrameView: UIView {
    let context = EAGLContext(api: .openGLES3)!
    private(set) var framebuffer: GLuint = 0
    private(set) var width: GLint = 0
    private(set) var height: GLint = 0
    private var renderbuffer: GLuint = 0

    override class var layerClass: AnyClass { CAEAGLLayer.self }

    override init(frame: CGRect) {
        super.init(frame: frame)
        let layer = layer as! CAEAGLLayer
        layer.isOpaque = true
        // Keeps the last frame when the engine skips one.
        layer.drawableProperties = [kEAGLDrawablePropertyRetainedBacking: true,
                                    kEAGLDrawablePropertyColorFormat: kEAGLColorFormatRGBA8]
        isUserInteractionEnabled = false
        EAGLContext.setCurrent(context)
        glGenFramebuffers(1, &framebuffer)
        glGenRenderbuffers(1, &renderbuffer)
    }

    required init?(coder: NSCoder) { fatalError() }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard bounds.width > 0, bounds.height > 0 else { return }
        EAGLContext.setCurrent(context)
        glBindFramebuffer(GLenum(GL_FRAMEBUFFER), framebuffer)
        glBindRenderbuffer(GLenum(GL_RENDERBUFFER), renderbuffer)
        context.renderbufferStorage(Int(GL_RENDERBUFFER), from: layer as! CAEAGLLayer)
        glFramebufferRenderbuffer(GLenum(GL_FRAMEBUFFER), GLenum(GL_COLOR_ATTACHMENT0),
                                  GLenum(GL_RENDERBUFFER), renderbuffer)
        glGetRenderbufferParameteriv(GLenum(GL_RENDERBUFFER), GLenum(GL_RENDERBUFFER_WIDTH), &width)
        glGetRenderbufferParameteriv(GLenum(GL_RENDERBUFFER), GLenum(GL_RENDERBUFFER_HEIGHT), &height)
    }

    func present() {
        glBindRenderbuffer(GLenum(GL_RENDERBUFFER), renderbuffer)
        context.presentRenderbuffer(Int(GL_RENDERBUFFER))
    }

    /// The largest 4:3 frame for a screen. It uses a whole multiple of the
    /// game's 320 x 240 pixels when that costs little space, so that all pixels
    /// have the same size.
    static func fit(in size: CGSize, scale: CGFloat) -> CGSize {
        let exact = min(size.width * scale / 320, size.height * scale / 240)
        let whole = exact.rounded(.down)
        let factor = whole / exact >= 0.95 ? whole : exact
        return CGSize(width: 320 * factor / scale, height: 240 * factor / scale)
    }
}
