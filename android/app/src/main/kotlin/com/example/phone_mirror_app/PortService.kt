package com.example.phone_mirror_app

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.IBinder
import android.os.PowerManager
import androidx.core.app.NotificationCompat
import java.net.ServerSocket
import java.net.Socket
import java.io.PrintWriter
import kotlinx.coroutines.*

class PortService : Service() {
    private var serverSocket: ServerSocket? = null
    private var isRunning = false
    private var wakeLock: PowerManager.WakeLock? = null
    private val serviceJob = Job()
    private val serviceScope = CoroutineScope(Dispatchers.IO + serviceJob)
    
    companion object {
        const val PORT = 5555
        const val NOTIFICATION_ID = 1
        const val CHANNEL_ID = "PortServiceChannel"
        var isServiceRunning = false
    }

    override fun onCreate() {
        super.onCreate()
        createNotificationChannel()
        acquireWakeLock()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (!isRunning) {
            startForeground(NOTIFICATION_ID, createNotification("Starting port service..."))
            startPortListener()
        }
        return START_STICKY
    }

    private fun startPortListener() {
        isRunning = true
        isServiceRunning = true
        
        serviceScope.launch {
            try {
                serverSocket = ServerSocket(PORT)
                updateNotification("Port $PORT is active")
                
                while (isRunning) {
                    try {
                        val clientSocket: Socket = serverSocket!!.accept()
                        handleClient(clientSocket)
                    } catch (e: Exception) {
                        if (isRunning) {
                            e.printStackTrace()
                        }
                    }
                }
            } catch (e: Exception) {
                e.printStackTrace()
                updateNotification("Error: ${e.message}")
            }
        }
    }

    private fun handleClient(socket: Socket) {
        serviceScope.launch {
            try {
                val output = PrintWriter(socket.getOutputStream(), true)
                output.println("Port Mirror Service - Connected to port $PORT")
                output.flush()
                
                // Keep connection alive until client disconnects
                socket.getInputStream().read()
                socket.close()
            } catch (e: Exception) {
                e.printStackTrace()
            }
        }
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "Port Service",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "Port listening service notification"
            }
            
            val notificationManager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            notificationManager.createNotificationChannel(channel)
        }
    }

    private fun createNotification(contentText: String): Notification {
        val notificationIntent = Intent(this, MainActivity::class.java)
        val pendingIntent = PendingIntent.getActivity(
            this, 0, notificationIntent,
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        )

        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle("Port Mirror Active")
            .setContentText(contentText)
            .setSmallIcon(android.R.drawable.ic_dialog_info)
            .setContentIntent(pendingIntent)
            .setOngoing(true)
            .build()
    }

    private fun updateNotification(contentText: String) {
        val notificationManager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        notificationManager.notify(NOTIFICATION_ID, createNotification(contentText))
    }

    private fun acquireWakeLock() {
        val powerManager = getSystemService(Context.POWER_SERVICE) as PowerManager
        wakeLock = powerManager.newWakeLock(
            PowerManager.PARTIAL_WAKE_LOCK,
            "PortService::WakeLock"
        )
        wakeLock?.acquire()
    }

    override fun onDestroy() {
        super.onDestroy()
        isRunning = false
        isServiceRunning = false
        
        serverSocket?.close()
        serverSocket = null
        
        serviceJob.cancel()
        
        wakeLock?.let {
            if (it.isHeld) {
                it.release()
            }
        }
    }

    override fun onBind(intent: Intent?): IBinder? {
        return null
    }
}
