package com.godot.game;

import android.os.Bundle;
import android.view.InputDevice;
import android.view.KeyEvent;

import androidx.activity.EdgeToEdge;
import androidx.core.splashscreen.SplashScreen;

import org.godotengine.godot.Godot;
import org.godotengine.godot.GodotActivity;

/**
 * Godot activity with TV remote normalisation.
 *
 * Godot treats any device with a D-pad source as a game controller, where
 * KEYCODE_DPAD_CENTER (the remote's OK button) has no button mapping. Events
 * from devices that are not gamepads or joysticks are therefore re-sent as
 * plain keyboard events, and OK becomes ENTER.
 */
public class GodotApp extends GodotActivity {
	private final Runnable updateWindowAppearance = () -> {
		Godot godot = getGodot();
		if (godot != null) {
			godot.enableImmersiveMode(godot.isInImmersiveMode(), true);
			godot.enableEdgeToEdge(godot.isInEdgeToEdgeMode(), true);
			godot.setSystemBarsAppearance();
		}
	};

	@Override
	public boolean dispatchKeyEvent(KeyEvent event) {
		return super.dispatchKeyEvent(normaliseRemoteKey(event));
	}

	static KeyEvent normaliseRemoteKey(KeyEvent event) {
		InputDevice device = event.getDevice();
		int sources = device != null ? device.getSources() : event.getSource();
		boolean isController =
				(sources & InputDevice.SOURCE_GAMEPAD) == InputDevice.SOURCE_GAMEPAD
				|| (sources & InputDevice.SOURCE_JOYSTICK) == InputDevice.SOURCE_JOYSTICK;
		int code = event.getKeyCode();
		boolean isCenter = code == KeyEvent.KEYCODE_DPAD_CENTER;
		boolean isDpad = isCenter
				|| code == KeyEvent.KEYCODE_DPAD_UP || code == KeyEvent.KEYCODE_DPAD_DOWN
				|| code == KeyEvent.KEYCODE_DPAD_LEFT || code == KeyEvent.KEYCODE_DPAD_RIGHT;
		if (isController || !isDpad) {
			return event;
		}
		return new KeyEvent(event.getDownTime(), event.getEventTime(), event.getAction(),
				isCenter ? KeyEvent.KEYCODE_ENTER : code, event.getRepeatCount(), event.getMetaState(),
				event.getDeviceId(), event.getScanCode(), event.getFlags(), InputDevice.SOURCE_KEYBOARD);
	}

	@Override
	public void onCreate(Bundle savedInstanceState) {
		SplashScreen splashScreen = SplashScreen.installSplashScreen(this);
		EdgeToEdge.enable(this);
		super.onCreate(savedInstanceState);

		Godot godot = getGodot();
		if (godot != null && godot.getDisableGodotSplash()) {
			splashScreen.setKeepOnScreenCondition(() -> godot.getRunStatus() != Godot.RunStatus.STARTED);
		}
	}

	@Override
	public void onResume() {
		super.onResume();
		updateWindowAppearance.run();
	}

	@Override
	public void onGodotMainLoopStarted() {
		super.onGodotMainLoopStarted();
		runOnUiThread(updateWindowAppearance);
	}
}
