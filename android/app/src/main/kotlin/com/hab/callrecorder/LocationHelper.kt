package com.hab.callrecorder

import android.Manifest
import android.content.Context
import android.content.SharedPreferences
import android.location.Address
import android.location.Geocoder
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.os.Build
import android.os.Bundle
import android.util.Log
import java.io.IOException
import java.util.Locale

class LocationHelper(
    private val context: Context,
    private val prefs: SharedPreferences
) {

    companion object {
        private const val TAG = "LocationHelper"
        private const val LOCATION_PROVIDER = LocationManager.GPS_PROVIDER
    }

    private val locationManager = context.getSystemService(Context.LOCATION_SERVICE) as LocationManager
    private val geocoder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
        Geocoder(context, Locale.US)
    } else {
        @Suppress("DEPRECATION")
        Geocoder(context, Locale.US)
    }

    private var lastLocation: Location? = null
    private val locationListener = object : LocationListener {
        override fun onLocationChanged(location: Location) {
            lastLocation = location
            Log.d(TAG, "Location updated: ${location.latitude}, ${location.longitude}")
        }

        override fun onStatusChanged(provider: String?, status: Int, extras: Bundle?) {}

        override fun onProviderEnabled(provider: String) {
            Log.d(TAG, "Location provider enabled: $provider")
        }

        override fun onProviderDisabled(provider: String) {
            Log.d(TAG, "Location provider disabled: $provider")
        }
    }

    init {
        startLocationUpdates()
    }

    private fun startLocationUpdates() {
        try {
            if (hasLocationPermission()) {
                locationManager.requestLocationUpdates(
                    LOCATION_PROVIDER,
                    5000, // 5 seconds
                    10f,  // 10 meters
                    locationListener
                )
                Log.d(TAG, "Location updates started")

                // Get last known location immediately
                lastLocation = locationManager.getLastKnownLocation(LOCATION_PROVIDER)
            }
        } catch (e: SecurityException) {
            Log.e(TAG, "Location permission denied", e)
        }
    }

    fun getLastKnownLocation(): Location? {
        return lastLocation
    }

    fun getAddressFromLocation(location: Location): String {
        return try {
            val addresses: List<Address> = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                geocoder.getFromLocation(location.latitude, location.longitude, 1)?.take(1) ?: emptyList()
            } else {
                @Suppress("DEPRECATION")
                geocoder.getFromLocation(location.latitude, location.longitude, 1)?.take(1) ?: emptyList()
            }

            if (addresses.isNotEmpty()) {
                val address = addresses[0]
                buildAddressString(address)
            } else {
                "Lat: ${location.latitude}, Lon: ${location.longitude}"
            }
        } catch (e: IOException) {
            Log.e(TAG, "Geocoding failed", e)
            "Lat: ${location.latitude}, Lon: ${location.longitude}"
        }
    }

    private fun buildAddressString(address: Address): String {
        val parts = mutableListOf<String>()

        address.thoroughfare?.let { parts.add(it) }
        address.subThoroughfare?.let { parts.add(it) }
        address.locality?.let { parts.add(it) }
        address.adminArea?.let { parts.add(it) }
        address.countryName?.let { parts.add(it) }

        return parts.joinToString(", ")
    }

    private fun hasLocationPermission(): Boolean {
        return context.checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION) ==
                android.content.pm.PackageManager.PERMISSION_GRANTED ||
               context.checkSelfPermission(Manifest.permission.ACCESS_COARSE_LOCATION) ==
                android.content.pm.PackageManager.PERMISSION_GRANTED
    }

    fun stopLocationUpdates() {
        try {
            locationManager.removeUpdates(locationListener)
            Log.d(TAG, "Location updates stopped")
        } catch (e: Exception) {
            Log.e(TAG, "Error stopping location updates", e)
        }
    }
}
