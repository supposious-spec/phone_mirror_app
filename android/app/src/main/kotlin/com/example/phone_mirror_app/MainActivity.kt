package com.example.phone_mirror_app

import android.content.Intent
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.net.InetAddress
import java.net.NetworkInterface

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.example.phone_mirror_app/port_service"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "startService" -> {
                    startPortService()
                    result.success(true)
                }
                "stopService" -> {
                    stopPortService()
                    result.success(true)
                }
                "isServiceRunning" -> {
                    result.success(PortService.isServiceRunning)
                }
                "getIpAddress" -> {
                    val ip = getLocalIpAddress()
                    result.success(ip)
                }
                else -> {
                    result.notImplemented()
                }
            }
        }
    }

    private fun startPortService() {
        val serviceIntent = Intent(this, PortService::class.java)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            startForegroundService(serviceIntent)
        } else {
            startService(serviceIntent)
        }
    }

    private fun stopPortService() {
        val serviceIntent = Intent(this, PortService::class.java)
        stopService(serviceIntent)
    }

    private fun getLocalIpAddress(): String? {
        try {
            val interfaces = NetworkInterface.getNetworkInterfaces()
            while (interfaces.hasMoreElements()) {
                val networkInterface = interfaces.nextElement()
                val addresses = networkInterface.inetAddresses
                
                while (addresses.hasMoreElements()) {
                    val address = addresses.nextElement()
                    if (!address.isLoopbackAddress && address is java.net.Inet4Address) {
                        return address.hostAddress
                    }
                }
            }
        } catch (e: Exception) {
            e.printStackTrace()
        }
        return null
    }
}
