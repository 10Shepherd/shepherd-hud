'use strict';

const hud = document.getElementById('shepherd-hud');

const elements = new Map();
const texts = new Map();
const widths = new Map();

function getElement(id) {
    let element = elements.get(id);

    if (!element) {
        element = document.getElementById(id);
        elements.set(id, element);
    }

    return element;
}

// Updates arrive many times a second and most values stay the same, so only touch the page when one changes
function setText(id, text) {
    if (!texts.has(id) || texts.get(id) !== text) {
        texts.set(id, text);
        getElement(id).textContent = text;
    }
}

function setWidth(id, percentage) {
    if (widths.get(id) !== percentage) {
        widths.set(id, percentage);
        getElement(id).style.width = `${percentage}%`;
    }
}

function applyLayout({ left, bottom, mapWidth, duration }) {
    const { style } = document.documentElement;

    style.setProperty('--left', `${left * 100}vw`);
    style.setProperty('--bottom', `${bottom * 100}vh`);
    style.setProperty('--map-width', `${mapWidth * 100}vw`);
    style.setProperty('--duration', `${duration}ms`);
}

function applyVehicle(state) {
    hud.classList.toggle('no-engine', !state.hasEngine);
    hud.classList.toggle('no-limit', !state.hasLimit);

    hud.classList.toggle('low-fuel', state.lowFuel);

    setText('speed', state.speed);
    setText('gear', state.gear);

    const isNumber = typeof state.speedLimit === 'number';
    setText('speed-limit', isNumber ? state.speedLimit : 'NONE');
    getElement('speed-limit').classList.toggle('no-number', !isNumber);
    hud.classList.toggle('speeding', isNumber && state.hasLimit && state.speed > state.speedLimit);

    setWidth('fuel', state.fuel);
}

function applyStatus(state) {
    setWidth('health', state.health);
    setWidth('armour', state.armour);

    const underwater = state.oxygen !== false;
    hud.classList.toggle('underwater', underwater);

    if (underwater) {
        setWidth('oxygen', state.oxygen);
    }
}

function applyUpdate(state) {
    hud.classList.toggle('visible', state.visible);
    document.body.classList.toggle('cinematic', state.cinematic);

    if (!state.visible) {
        return;
    }

    hud.classList.toggle('in-vehicle', state.inVehicle);

    setText('direction', state.direction);
    setText('postal', state.postal);
    setText('street', state.street);
    setText('area', state.area);
    setText('time', state.time);
    setText('route', state.route);
    setText('voice-range', state.voiceRange);
    getElement('voice').classList.toggle('talking', Boolean(state.talking));

    applyStatus(state);

    if (state.inVehicle) {
        applyVehicle(state);
    }
}

const HANDLERS = {
    'shepherd-hud:layout': applyLayout,
    'shepherd-hud:update': applyUpdate
};

window.addEventListener('message', ({ data }) => {
    const handler = HANDLERS[data.action];

    if (handler) {
        handler(data.data);
    }
});

if (typeof GetParentResourceName === 'function') {
    fetch(`https://${GetParentResourceName()}/shepherd-hud:ready`, {
        method: 'POST',
        body: '{}'
    });
}
