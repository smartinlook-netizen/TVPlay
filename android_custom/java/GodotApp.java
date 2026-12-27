package com.godot.game;

import android.content.Context;
import android.net.wifi.WifiManager;
import android.os.Build;
import android.os.Bundle;
import android.util.Log;
import android.view.InputDevice;
import android.view.KeyEvent;
import android.view.SurfaceView;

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

	private WifiManager.WifiLock wifiLock;

	/**
	 * Called from GDScript. Renders everything, menus included, at this many
	 * lines and lets the display hardware enlarge it. Drawing and copying a
	 * full 1080p picture is what slow TV chips struggle with most.
	 */
	public void setRenderHeight(int lines) {
		runOnUiThread(() -> {
			try {
				SurfaceView view = getGodot().getRenderView().getView();
				int w = view.getWidth();
				int h = view.getHeight();
				if (w <= 0 || h <= 0 || lines >= h) {
					view.getHolder().setSizeFromLayout();
				} else {
					view.getHolder().setFixedSize(Math.round(lines * (float) w / h / 2f) * 2, lines);
				}
			} catch (Exception e) {
				Log.w("TVPlay", "Could not change the render size", e);
			}
		});
	}

	/** Keeps the Wi-Fi radio awake, or phone controllers lag by up to 300 ms. */
	private void holdWifi(boolean on) {
		try {
			if (wifiLock == null) {
				WifiManager wifi = (WifiManager) getApplicationContext().getSystemService(Context.WIFI_SERVICE);
				int mode = Build.VERSION.SDK_INT >= 29 ? WifiManager.WIFI_MODE_FULL_LOW_LATENCY : WifiManager.WIFI_MODE_FULL_HIGH_PERF;
				wifiLock = wifi.createWifiLock(mode, "tvplay:phones");
				wifiLock.setReferenceCounted(false);
			}
			if (on) {
				wifiLock.acquire();
			} else {
				wifiLock.release();
			}
		} catch (Exception e) {
			Log.w("TVPlay", "No Wi-Fi lock", e);
		}
	}

	@Override
	public void onPause() {
		holdWifi(false);
		super.onPause();
	}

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
		holdWifi(true);
	}

	@Override
	public void onGodotMainLoopStarted() {
		super.onGodotMainLoopStarted();
		runOnUiThread(updateWindowAppearance);
	}
}
