const { VirtualGamepad } = require("virtual-gamepad");

const RADIUS = 56; // the ring, in points
const MARGIN = RADIUS + 8; // the ring's center, from the edges of its bar
const DEAD_ZONE = 14; // a smaller movement gives no direction
const SWITCH_RATIO = 1.35; // how far past a diagonal the thumb must go to change axis
const BUTTONS = { up: 12, down: 13, left: 14, right: 15 };

// A joystick for the left thumb. A drag works anywhere on the left half of the
// screen. The ring stays in the bar beside the picture, because a ring under the
// thumb hides the menus.
//
// It presses the direction buttons of the virtual gamepad, because the game
// moves in four directions and repeats a held button at its own rate in menus.
class Joystick {
    constructor(parent) {
        this.pointer = null;
        this.direction = null;

        this.zone = document.createElement("div");
        this.zone.className = "joystick-zone";
        this.ring = document.createElement("div");
        this.ring.className = "joystick-ring";
        this.knob = document.createElement("div");
        this.knob.className = "joystick-knob";
        this.ring.appendChild(this.knob);
        this.zone.appendChild(this.ring);
        // First, so that the buttons on the left stay above it.
        parent.prepend(this.zone);

        this.zone.addEventListener("pointerdown", (e) => this.start(e));
        this.zone.addEventListener("pointermove", (e) => this.move(e));
        for (const type of ["pointerup", "pointercancel", "lostpointercapture"]) {
            this.zone.addEventListener(type, (e) => {
                if (e.pointerId === this.pointer) this.release();
            });
        }
        window.addEventListener("resize", () => this.rest());
        window.addEventListener("blur", () => this.release());
        document.addEventListener("visibilitychange", () => this.release());
        this.rest();
    }

    start(e) {
        if (this.pointer !== null) return;
        this.pointer = e.pointerId;
        try {
            // Keeps the drag when the thumb crosses into the right half.
            this.zone.setPointerCapture(e.pointerId);
        } catch {
            // The test events have no active pointer to capture.
        }
        this.center = { x: e.clientX, y: e.clientY };
        this.draw(0, 0);
        this.ring.classList.add("active");
    }

    move(e) {
        if (e.pointerId !== this.pointer) return;
        let x = e.clientX - this.center.x;
        let y = e.clientY - this.center.y;
        const distance = Math.hypot(x, y);
        if (distance > RADIUS) {
            // The center follows the thumb, so that a reversal is short.
            const excess = 1 - RADIUS / distance;
            this.center.x += x * excess;
            this.center.y += y * excess;
            x -= x * excess;
            y -= y * excess;
        }
        this.draw(x, y);
        this.set(Joystick.directionFor(x, y, this.direction));
    }

    // Near a diagonal, keeps the current axis so that the direction is steady.
    static directionFor(x, y, current) {
        const [width, height] = [Math.abs(x), Math.abs(y)];
        if (Math.hypot(x, y) < DEAD_ZONE) return null;
        let horizontal = width > height;
        if (current === "left" || current === "right") horizontal = height < width * SWITCH_RATIO;
        else if (current) horizontal = width > height * SWITCH_RATIO;
        if (horizontal) return x < 0 ? "left" : "right";
        return y < 0 ? "up" : "down";
    }

    set(direction) {
        if (direction === this.direction) return;
        this.direction = direction;
        for (const name in BUTTONS) VirtualGamepad.instance.buttons[BUTTONS[name]].pressed = name === direction;
    }

    // The width of the free bar on the left of the picture.
    static barWidth() {
        return Graphics._canvas ? Graphics._canvas.getBoundingClientRect().left : 0;
    }

    // Shows a faint ring that marks where the thumb can rest.
    rest() {
        if (this.pointer !== null) return;
        this.center = { x: Joystick.barWidth(), y: window.innerHeight * 0.65 };
        this.draw(0, 0);
    }

    // Draws the ring at the thumb's height, but beside the picture.
    draw(x, y) {
        const left = Math.min(this.center.x, Math.max(Joystick.barWidth() - MARGIN, MARGIN));
        const top = Math.min(Math.max(this.center.y, MARGIN), window.innerHeight - MARGIN);
        this.ring.style.transform = `translate(${left - RADIUS}px, ${top - RADIUS}px)`;
        this.knob.style.transform = `translate(${x}px, ${y}px)`;
    }

    release() {
        this.pointer = null;
        this.set(null);
        this.ring.classList.remove("active");
        this.rest();
    }
}

module.exports = { Joystick };
