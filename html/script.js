'use strict';

const hud = document.getElementById('shepherd-hud');

function setText(id, text) {
    document.getElementById(id).textContent = text;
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
    document.getElementById('speed-limit').classList.toggle('no-number', !isNumber);
    hud.classList.toggle('speeding', isNumber && state.hasLimit && state.speed > state.speedLimit);

    document.getElementById('fuel').style.width = `${state.fuel}%`;
}

function applyStatus(state) {
    document.getElementById('health').style.width = `${state.health}%`;
    document.getElementById('armour').style.width = `${state.armour}%`;

    const underwater = state.oxygen !== false;
    hud.classList.toggle('underwater', underwater);

    if (underwater) {
        document.getElementById('oxygen').style.width = `${state.oxygen}%`;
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
    document.getElementById('voice').classList.toggle('talking', Boolean(state.talking));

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
