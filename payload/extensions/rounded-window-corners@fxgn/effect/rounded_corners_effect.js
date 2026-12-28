/** @file Binds the actual corner rounding shader to the windows. */
var _a;
import Cogl from 'gi://Cogl';
import GObject from 'gi://GObject';
import Shell from 'gi://Shell';
import { readShader } from '../utils/file.js';
import { getPref } from '../utils/settings.js';
const [declarations, code] = await readShader(import.meta.url, 'shader/rounded_corners.frag');
/** Moves bounds `[x1, y1, x2, y2]` so that `(x, y)` becomes the origin. */
function shiftBounds(bounds, x, y) {
    return [bounds[0] - x, bounds[1] - y, bounds[2] - x, bounds[3] - y];
}
/**
 * The offscreen texture's rectangle `[x, y, width, height]` in actor
 * coordinates, matching Mutter 50's `_clutter_actor_box_enlarge_for_effects()`.
 */
function textureRect(volume) {
    const origin = volume.get_origin();
    const width = Math.round(volume.get_width()) + 3;
    const height = Math.round(volume.get_height()) + 3;
    const x = Math.ceil(origin.x + volume.get_width() + 0.75) - width;
    const y = Math.ceil(origin.y + volume.get_height() + 0.75) - height;
    return [x, y, width, height];
}
class Uniforms {
    bounds = 0;
    clipRadius = 0;
    borderWidth = 0;
    borderColor = 0;
    borderedAreaBounds = 0;
    borderedAreaClipRadius = 0;
    exponent = 0;
    pixelStep = 0;
}
export const RoundedCornersEffect = GObject.registerClass({}, class Effect extends Shell.GLSLEffect {
    /**
     * To store a uniform value, we need to know its location in the shader,
     * which is done by calling `this.get_uniform_location()`. This is
     * expensive, so we cache the location of uniforms when the shader is
     * created.
     */
    static uniforms = new Uniforms();
    #bounds = [0, 0, 0, 0];
    #borderedAreaBounds = [0, 0, 0, 0];
    #mapping = '';
    constructor() {
        super();
        for (const k in Effect.uniforms) {
            Effect.uniforms[k] =
                this.get_uniform_location(k);
        }
    }
    vfunc_build_pipeline() {
        this.add_glsl_snippet(Cogl.SnippetHook.FRAGMENT, declarations, code, false);
    }
    /**
     * Update uniforms of the shader.
     * For more information, see the comments in the shader file.
     *
     * @param config - Rounded corners configuration
     * @param windowBounds - Bounds of the window without padding
     */
    updateUniforms(config, windowBounds) {
        const borderWidth = getPref('border-width');
        const borderColor = config.borderColor;
        const outerRadius = config.borderRadius;
        const { padding, smoothing } = config;
        const bounds = [
            windowBounds.x1 + padding.left,
            windowBounds.y1 + padding.top,
            windowBounds.x2 - padding.right,
            windowBounds.y2 - padding.bottom,
        ];
        const borderedAreaBounds = [
            bounds[0] + borderWidth,
            bounds[1] + borderWidth,
            bounds[2] - borderWidth,
            bounds[3] - borderWidth,
        ];
        let borderedAreaRadius = outerRadius - borderWidth;
        if (borderedAreaRadius < 0.001) {
            borderedAreaRadius = 0.0;
        }
        const pixelStep = [
            1 / this.actor.get_width(),
            1 / this.actor.get_height(),
        ];
        this.#bounds = bounds;
        this.#borderedAreaBounds = borderedAreaBounds;
        this.#mapping = '';
        // This is needed for squircle corners
        let exponent = smoothing * 10 + 2;
        let radius = outerRadius * 0.5 * exponent;
        const maxRadius = Math.min(bounds[2] - bounds[0], bounds[3] - bounds[1]);
        if (radius > maxRadius) {
            exponent *= maxRadius / radius;
            radius = maxRadius;
        }
        borderedAreaRadius *= radius / outerRadius;
        this.#setUniforms(bounds, radius, borderWidth, borderColor, borderedAreaBounds, borderedAreaRadius, pixelStep, exponent);
    }
    #setUniforms(bounds, radius, borderWidth, borderColor, borderedAreaBounds, borderedAreaRadius, pixelStep, exponent) {
        const uniforms = Effect.uniforms;
        this.set_uniform_float(uniforms.bounds, 4, bounds);
        this.set_uniform_float(uniforms.clipRadius, 1, [radius]);
        this.set_uniform_float(uniforms.borderWidth, 1, [borderWidth]);
        this.set_uniform_float(uniforms.borderColor, 4, borderColor);
        this.set_uniform_float(uniforms.borderedAreaBounds, 4, borderedAreaBounds);
        this.set_uniform_float(uniforms.borderedAreaClipRadius, 1, [
            borderedAreaRadius,
        ]);
        this.set_uniform_float(uniforms.pixelStep, 2, pixelStep);
        this.set_uniform_float(uniforms.exponent, 1, [exponent]);
        this.queue_repaint();
    }
    /**
     * Remap bounds into offscreen texture coordinates right before painting
     * so Wayland clients drawing outside their main surface (subsurfaces /
     * shadows such as JetBrains WLToolkit, winit, libdecor) clip accurately.
     */
    vfunc_paint_target(node, paintContext) {
        const volume = this.actor?.get_paint_volume();
        if (volume) {
            const [x, y, width, height] = textureRect(volume);
            const mapping = [x, y, width, height].join();
            if (mapping !== this.#mapping) {
                this.#mapping = mapping;
                const uniforms = Effect.uniforms;
                this.set_uniform_float(uniforms.bounds, 4, shiftBounds(this.#bounds, x, y));
                this.set_uniform_float(uniforms.borderedAreaBounds, 4, shiftBounds(this.#borderedAreaBounds, x, y));
                this.set_uniform_float(uniforms.pixelStep, 2, [1 / width, 1 / height]);
            }
        }
        super.vfunc_paint_target(node, paintContext);
    }
});
