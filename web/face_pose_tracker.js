// Shared face landmark, blink liveness, and face-template collector.
// Both Face Registration and Scan Attendance use this one engine.
(function () {
  'use strict';

  let currentTargetPose = null;
  let lastDetectedPose = null;
  let currentFeedback = 'Preparing the face landmark engine...';
  let latestFaceSignature = null;
  let cachedVideo = null;
  let lastVideo = null;
  let faceMesh = null;
  let faceMeshBusy = false;
  let modelError = null;
  let blinkState = 'calibrating';
  let openEyeSamples = [];
  let baselineEar = 0;
  let closedAt = 0;
  const signatureCanvas = document.createElement('canvas');
  const signatureContext = signatureCanvas.getContext('2d', {
    willReadFrequently: true,
  });

  function distance(a, b) {
    return Math.hypot(a.x - b.x, a.y - b.y);
  }

  function findActiveVideo() {
    if (
      cachedVideo &&
      cachedVideo.isConnected &&
      cachedVideo.videoWidth > 0 &&
      cachedVideo.videoHeight > 0 &&
      !cachedVideo.paused
    ) {
      return cachedVideo;
    }

    const videos = [];
    const visited = new Set();
    function inspect(root) {
      if (!root || visited.has(root)) return;
      visited.add(root);
      try {
        if (root.tagName === 'VIDEO') videos.push(root);
        if (root.querySelectorAll) {
          root.querySelectorAll('video').forEach((video) => videos.push(video));
          root.querySelectorAll('*').forEach((element) => {
            if (element.shadowRoot) inspect(element.shadowRoot);
          });
        }
      } catch (_) {}
    }
    inspect(document);

    cachedVideo =
      videos.find(
        (video) =>
          video.isConnected &&
          video.videoWidth > 0 &&
          video.videoHeight > 0 &&
          !video.paused,
      ) || null;
    return cachedVideo;
  }

  function resetBlinkState() {
    blinkState = 'calibrating';
    openEyeSamples = [];
    baselineEar = 0;
    closedAt = 0;
  }

  function faceBounds(landmarks) {
    let minX = 1;
    let maxX = 0;
    let minY = 1;
    let maxY = 0;
    landmarks.forEach((point) => {
      minX = Math.min(minX, point.x);
      maxX = Math.max(maxX, point.x);
      minY = Math.min(minY, point.y);
      maxY = Math.max(maxY, point.y);
    });
    return {
      minX,
      maxX,
      minY,
      maxY,
      width: maxX - minX,
      height: maxY - minY,
    };
  }

  function eyeAspectRatio(
    landmarks,
    outer,
    upperA,
    upperB,
    lowerA,
    lowerB,
    inner,
  ) {
    const horizontal = distance(landmarks[outer], landmarks[inner]);
    if (horizontal < 0.001) return 0;
    return (
      (distance(landmarks[upperA], landmarks[lowerA]) +
        distance(landmarks[upperB], landmarks[lowerB])) /
      (2 * horizontal)
    );
  }

  function combinedEar(landmarks) {
    const left = eyeAspectRatio(landmarks, 33, 160, 158, 144, 153, 133);
    const right = eyeAspectRatio(landmarks, 362, 385, 387, 373, 380, 263);
    return { left, right, value: (left + right) / 2 };
  }

  function isFaceAligned(landmarks) {
    const bounds = faceBounds(landmarks);
    const nose = landmarks[1];
    const centered =
      nose.x >= 0.15 && nose.x <= 0.85 && nose.y >= 0.12 && nose.y <= 0.88;
    const sized =
      bounds.width >= 0.08 &&
      bounds.width <= 0.95 &&
      bounds.height >= 0.10 &&
      bounds.height <= 0.95;
    return centered && sized;
  }

  function updateFaceSignature(video, landmarks) {
    if (!video || video.videoWidth < 2 || video.videoHeight < 2) return;
    const bounds = faceBounds(landmarks);
    const paddingX = bounds.width * 0.16;
    const paddingY = bounds.height * 0.14;
    const left = Math.max(0, bounds.minX - paddingX);
    const top = Math.max(0, bounds.minY - paddingY);
    const width = Math.min(1 - left, bounds.width + paddingX * 2);
    const height = Math.min(1 - top, bounds.height + paddingY * 2);
    if (width <= 0 || height <= 0) return;

    signatureCanvas.width = 24;
    signatureCanvas.height = 24;
    try {
      signatureContext.drawImage(
        video,
        left * video.videoWidth,
        top * video.videoHeight,
        width * video.videoWidth,
        height * video.videoHeight,
        0,
        0,
        signatureCanvas.width,
        signatureCanvas.height,
      );
      const pixels = signatureContext.getImageData(0, 0, 24, 24).data;
      const grayscale = [];
      for (let index = 0; index < pixels.length; index += 4) {
        grayscale.push(
          0.299 * pixels[index] +
            0.587 * pixels[index + 1] +
            0.114 * pixels[index + 2],
        );
      }
      const mean =
        grayscale.reduce((sum, value) => sum + value, 0) / grayscale.length;
      const variance =
        grayscale.reduce(
          (sum, value) => sum + (value - mean) ** 2,
          0,
        ) / grayscale.length;
      const deviation = Math.max(8, Math.sqrt(variance));
      const texture = grayscale.map(
        (value) => Math.round(((value - mean) / deviation) * 1000) / 1000,
      );

      const eyeDistance = Math.max(
        0.001,
        distance(landmarks[33], landmarks[263]),
      );
      const anchors = [
        10, 152, 234, 454, 1, 4, 6, 9, 13, 14, 61, 291, 78, 308, 168, 197,
      ];
      const geometry = anchors.flatMap((index) => [
        Math.round(
          ((landmarks[index].x - landmarks[1].x) / eyeDistance) * 1000,
        ) / 1000,
        Math.round(
          ((landmarks[index].y - landmarks[1].y) / eyeDistance) * 1000,
        ) / 1000,
      ]);
      latestFaceSignature = JSON.stringify(texture.concat(geometry));
    } catch (_) {
      // Keep the latest good template when a transient canvas read fails.
    }
  }

  function triggerBlinkSuccess() {
    lastDetectedPose = 'blink';
    currentFeedback = 'Live blink verified. Capturing face automatically...';
    currentTargetPose = null;
    resetBlinkState();
    try {
      window.dispatchEvent(
        new CustomEvent('face_pose_detected', {
          detail: { pose: 'blink' },
        }),
      );
    } catch (_) {}
  }

  function processLandmarks(landmarks) {
    updateFaceSignature(lastVideo, landmarks);

    if (!currentTargetPose) {
      currentFeedback = '✓ Face detected & aligned.';
      return;
    }

    if (!isFaceAligned(landmarks)) {
      currentFeedback = 'Position your face in front of the camera.';
      resetBlinkState();
      return;
    }

    const eyes = combinedEar(landmarks);
    if (eyes.left < 0.08 || eyes.right < 0.08) {
      currentFeedback = 'Keep both eyes clearly visible and look at the camera.';
      resetBlinkState();
      return;
    }

    if (blinkState === 'calibrating') {
      if (eyes.value < 0.12) {
        currentFeedback = 'Open your eyes naturally while the camera calibrates.';
        return;
      }
      openEyeSamples.push(eyes.value);
      currentFeedback = 'Face aligned. Keep still while eye position is calibrated...';
      if (openEyeSamples.length >= 4) {
        baselineEar =
          openEyeSamples.reduce((sum, value) => sum + value, 0) /
          openEyeSamples.length;
        blinkState = 'armed';
        currentFeedback = '✓ Face verified! Blink once to capture automatically.';
      }
      return;
    }

    if (blinkState === 'armed') {
      if (eyes.value > baselineEar * 0.84) {
        baselineEar = baselineEar * 0.92 + eyes.value * 0.08;
      }
      if (eyes.value <= baselineEar * 0.72) {
        blinkState = 'closed';
        closedAt = performance.now();
        currentFeedback = 'Blink detected. Reopen your eyes...';
      } else {
        currentFeedback = '✓ Face verified! Blink once to capture automatically.';
      }
      return;
    }

    if (blinkState === 'closed') {
      const elapsed = performance.now() - closedAt;
      if (elapsed > 900) {
        currentFeedback = 'Keep blinks natural, then try again.';
        resetBlinkState();
        return;
      }
      if (eyes.value >= baselineEar * 0.76 && elapsed >= 30) {
        triggerBlinkSuccess();
      }
    }
  }

  function handleFaceMeshResults(results) {
    const faces = results.multiFaceLandmarks || [];
    if (faces.length !== 1) {
      currentFeedback =
        faces.length > 1
          ? 'Multiple faces detected. Center only one face.'
          : 'Looking for face... Please look into the camera.';
      resetBlinkState();
      return;
    }
    processLandmarks(faces[0]);
  }

  function initializeFaceMesh() {
    if (!window.FaceMesh) {
      modelError = 'Face landmark runtime could not load. Refresh and try again.';
      return;
    }
    try {
      faceMesh = new window.FaceMesh({
        locateFile: (file) => `mediapipe/${file}`,
      });
      faceMesh.setOptions({
        maxNumFaces: 2,
        refineLandmarks: true,
        minDetectionConfidence: 0.5,
        minTrackingConfidence: 0.5,
      });
      faceMesh.onResults(handleFaceMeshResults);
    } catch (_) {
      modelError = 'Face landmark runtime could not start. Refresh and try again.';
      faceMesh = null;
    }
  }

  async function processFrame() {
    if (modelError) {
      currentFeedback = modelError;
      return;
    }
    if (!faceMesh) {
      currentFeedback = 'Loading face landmark engine...';
      return;
    }
    const video = findActiveVideo();
    if (!video) {
      currentFeedback = 'Waiting for camera stream. Allow camera access and retry.';
      return;
    }
    if (faceMeshBusy) return;

    faceMeshBusy = true;
    lastVideo = video;
    try {
      await faceMesh.send({ image: video });
    } catch (_) {
      currentFeedback = 'Face analysis is running...';
    } finally {
      faceMeshBusy = false;
    }
  }

  window._setTargetPose = function (pose) {
    currentTargetPose = pose || null;
    lastDetectedPose = null;
    if (currentTargetPose) {
      resetBlinkState();
      currentFeedback = 'Position your face in front of camera, then blink once.';
    }
  };

  window._getLastDetectedPose = function () {
    return lastDetectedPose;
  };

  window._clearLastDetectedPose = function () {
    lastDetectedPose = null;
  };

  window._getLivenessFeedback = function () {
    return currentFeedback;
  };

  window._getFaceSignature = function () {
    return latestFaceSignature;
  };

  window._downloadFile = function (fileName, mimeType, base64Content) {
    try {
      var binaryStr = atob(base64Content);
      var len = binaryStr.length;
      var bytes = new Uint8Array(len);
      for (var i = 0; i < len; i++) {
        bytes[i] = binaryStr.charCodeAt(i);
      }
      var blob = new Blob([bytes], { type: mimeType });
      var url = URL.createObjectURL(blob);
      var a = document.createElement('a');
      a.href = url;
      a.download = fileName;
      document.body.appendChild(a);
      a.click();
      setTimeout(function () {
        document.body.removeChild(a);
        URL.revokeObjectURL(url);
      }, 200);
      return true;
    } catch (e) {
      console.error('Download error:', e);
      return false;
    }
  };

  initializeFaceMesh();
  setInterval(processFrame, 50);
})();
