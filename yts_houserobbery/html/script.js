let pins = [];
let currentPinIndex = 0;
let attempts = 3;
let pinCount = 5;
let isActive = false;
let moveInterval = null;
let moveDirection = 1;
let moveSpeed = 2;

window.addEventListener("blur", () => endGame(false));

window.addEventListener("message", (event) => {
  if (event.data.action === "start") {
    if (isActive) return;
    document.getElementById("container").style.display = "block";
    startMinigame();
  }
});

function startMinigame() {
  isActive = true;
  attempts = 3;
  currentPinIndex = 0;
  pins = [];

  document.getElementById("attempts-count").textContent = attempts;
  document.getElementById("total-pins").textContent = pinCount;

  const lockDisplay = document.getElementById("lock-display");
  lockDisplay.innerHTML = "";

  for (let i = 0; i < pinCount; i++) {
    const sweetSpot = Math.floor(Math.random() * 60) + 20;
    pins.push({
      element: null,
      sweetSpot: sweetSpot,
      currentHeight: 0,
      isSet: false,
      tolerance: 10,
    });

    const container = document.createElement("div");
    container.className = "pin-container";

    const chamber = document.createElement("div");
    chamber.className = "pin-chamber";

    const pin = document.createElement("div");
    pin.className = "pin";
    pin.id = `pin-${i}`;

    const sweetSpotDiv = document.createElement("div");
    sweetSpotDiv.className = "sweet-spot";
    sweetSpotDiv.style.bottom = `${sweetSpot}%`;

    const number = document.createElement("div");
    number.className = "pin-number";
    number.textContent = i + 1;

    chamber.appendChild(sweetSpotDiv);
    chamber.appendChild(pin);
    container.appendChild(chamber);
    container.appendChild(number);
    lockDisplay.appendChild(container);

    pins[i].element = pin;
  }

  updateCurrentPinDisplay();
  startAutoMove();
  document.addEventListener("keydown", handleKeyPress);
}

function startAutoMove() {
  if (moveInterval) clearInterval(moveInterval);

  moveInterval = setInterval(() => {
    if (!isActive) return;

    const currentPin = pins[currentPinIndex];
    if (!currentPin || currentPin.isSet) return;

    currentPin.currentHeight += moveDirection * moveSpeed;

    if (currentPin.currentHeight >= 100) {
      currentPin.currentHeight = 100;
      moveDirection = -1;
    } else if (currentPin.currentHeight <= 0) {
      currentPin.currentHeight = 0;
      moveDirection = 1;
    }

    currentPin.element.style.bottom = `${currentPin.currentHeight}%`;
  }, 30);
}

function handleKeyPress(e) {
  if (!isActive) return;

  if (e.key === " ") {
    e.preventDefault();
    attemptSetPin();
  }
}

function attemptSetPin() {
  const currentPin = pins[currentPinIndex];
  if (!currentPin) return;

  const difference = Math.abs(currentPin.currentHeight - currentPin.sweetSpot);

  if (difference <= currentPin.tolerance) {
    currentPin.isSet = true;
    currentPin.element.classList.add("set");
    currentPin.element.classList.remove("active");

    currentPinIndex++;

    if (currentPinIndex >= pinCount) {
      setTimeout(() => {
        endGame(true);
      }, 300);
    } else {
      moveDirection = 1;
      moveSpeed = Math.random() * 2 + 1.5;
      updateCurrentPinDisplay();
    }
  } else {
    attempts--;
    document.getElementById("attempts-count").textContent = attempts;

    currentPin.currentHeight = 0;
    currentPin.element.style.bottom = "0%";
    moveDirection = 1;

    if (attempts <= 0) {
      endGame(false);
    }
  }
}

function updateCurrentPinDisplay() {
  document.getElementById("current-pin").textContent = currentPinIndex + 1;

  pins.forEach((pin, index) => {
    if (index === currentPinIndex && !pin.isSet) {
      pin.element.classList.add("active");
    } else if (!pin.isSet) {
      pin.element.classList.remove("active");
    }
  });
}

function endGame(success) {
  isActive = false;
  if (moveInterval) {
    clearInterval(moveInterval);
    moveInterval = null;
  }
  document.removeEventListener("keydown", handleKeyPress);

  if (success) {
    fetch(`https://${GetParentResourceName()}/success`, { method: "POST" });
  } else {
    fetch(`https://${GetParentResourceName()}/fail`, { method: "POST" });
  }

  document.getElementById("container").style.display = "none";
}
