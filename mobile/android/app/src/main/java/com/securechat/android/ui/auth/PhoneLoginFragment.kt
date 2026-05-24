package com.securechat.android.ui.auth

import android.os.Bundle
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.Toast
import androidx.fragment.app.Fragment
import androidx.lifecycle.lifecycleScope
import com.google.android.material.button.MaterialButton
import com.google.android.material.textfield.TextInputEditText
import com.securechat.android.R
import kotlinx.coroutines.launch
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL
import java.security.MessageDigest

class PhoneLoginFragment : Fragment() {
    private lateinit var phoneInput: TextInputEditText
    private lateinit var sendCodeButton: MaterialButton

    override fun onCreateView(inflater: LayoutInflater, container: ViewGroup?, savedInstanceState: Bundle?): View? {
        val view = inflater.inflate(R.layout.fragment_phone_login, container, false)
        phoneInput = view.findViewById(R.id.phone_input)
        sendCodeButton = view.findViewById(R.id.send_code_button)

        sendCodeButton.setOnClickListener {
            val phone = phoneInput.text?.toString()?.trim() ?: return@setOnClickListener
            if (phone.length < 10) {
                phoneInput.error = "Enter a valid phone number"
                return@setOnClickListener
            }
            requestOtp(phone)
        }

        return view
    }

    private fun requestOtp(phone: String) {
        lifecycleScope.launch {
            sendCodeButton.isEnabled = false
            sendCodeButton.text = "Sending..."

            val salt = java.util.UUID.randomUUID().toString()
            val hash = MessageDigest.getInstance("SHA-256")
                .digest("$salt$phone".toByteArray())
                .joinToString("") { "%02x".format(it) }
            val phoneHash = "sha256$$salt$$hash"

            try {
                val url = URL("https://api.securechat.io/v1/auth/request-otp")
                val conn = url.openConnection() as HttpURLConnection
                conn.requestMethod = "POST"
                conn.setRequestProperty("Content-Type", "application/json")
                conn.doOutput = true

                val body = JSONObject().apply {
                    put("phone_hash", phoneHash)
                    put("region", "US")
                }
                conn.outputStream.write(body.toString().toByteArray())

                if (conn.responseCode == 200) {
                    val response = JSONObject(conn.inputStream.bufferedReader().readText())
                    val otpId = response.getString("otp_id")
                    parentFragmentManager.beginTransaction()
                        .replace(R.id.fragment_container, OTPVerificationFragment.newInstance(otpId, phoneHash))
                        .addToBackStack(null)
                        .commit()
                } else {
                    Toast.makeText(requireContext(), "Failed to send OTP", Toast.LENGTH_SHORT).show()
                }
                conn.disconnect()
            } catch (e: Exception) {
                Toast.makeText(requireContext(), "Network error: ${e.message}", Toast.LENGTH_SHORT).show()
            } finally {
                sendCodeButton.isEnabled = true
                sendCodeButton.text = "Send Verification Code"
            }
        }
    }
}
