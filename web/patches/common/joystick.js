const { VirtualGamepad } = require("virtual-gamepad");

const RADIUS = 56; // the ring, in points
const DEAD_ZONE = 14; // a smaller movement gives no direction
const SWITCH_RATIO = 1.35; // how far past a diagonal the thumb must go to change axis
const BUTTONS = { up: 12, down: 13, left: 14, right: 15 };

// A joystick that appears under the thumb, anywhere on the left half.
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
        window.addEventListener("blur", () => this.release());
        document.addEventListener("visibilitychange", () => this.release());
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
            // The ring follows the thumb, so that a reversal is short.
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

    draw(x, y) {
        this.ring.style.transform = `translate(${this.center.x - RADIUS}px, ${this.center.y - RADIUS}px)`;
        this.knob.style.transform = `translate(${x}px, ${y}px)`;
    }

    release() {
        this.pointer = null;
        this.set(null);
        this.ring.classList.remove("active");
    }
}

module.exports = { Joystick };
