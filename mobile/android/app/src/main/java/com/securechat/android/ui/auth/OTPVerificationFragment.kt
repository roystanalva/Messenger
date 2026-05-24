package com.securechat.android.ui.auth

import android.os.Bundle
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.Toast
import androidx.fragment.app.Fragment
import androidx.lifecycle.lifecycleScope
import com.google.android.material.textfield.TextInputEditText
import com.securechat.android.R
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import org.json.JSONArray
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL

class OTPVerificationFragment : Fragment() {
    private var otpId: String = ""
    private var phoneHash: String = ""

    companion object {
        fun newInstance(otpId: String, phoneHash: String) = OTPVerificationFragment().apply {
            arguments = Bundle().apply {
                putString("otp_id", otpId)
                putString("phone_hash", phoneHash)
            }
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        otpId = arguments?.getString("otp_id") ?: ""
        phoneHash = arguments?.getString("phone_hash") ?: ""
    }

    override fun onCreateView(inflater: LayoutInflater, container: ViewGroup?, savedInstanceState: Bundle?): View? {
        val view = inflater.inflate(R.layout.fragment_otp_verification, container, false)
        val otpInput = view.findViewById<TextInputEditText>(R.id.otp_input)

        otpInput.setOnEditorActionListener { _, _, _ ->
            verifyOtp(otpInput.text?.toString() ?: "")
            true
        }

        return view
    }

    private fun verifyOtp(code: String) {
        if (code.length != 6) {
            Toast.makeText(requireContext(), "Enter the 6-digit code", Toast.LENGTH_SHORT).show()
            return
        }

        lifecycleScope.launch {
            try {
                val url = URL("https://api.securechat.io/v1/auth/verify-otp")
                val conn = url.openConnection() as HttpURLConnection
                conn.requestMethod = "POST"
                conn.setRequestProperty("Content-Type", "application/json")
                conn.doOutput = true

                val body = JSONObject().apply {
                    put("otp_id", otpId)
                    put("otp_code", code)
                    put("identity_key", "")
                    put("signed_pre_key", JSONObject().apply {
                        put("key", "")
                        put("signature", "")
                    })
                    put("one_time_pre_keys", JSONArray())
                }
                conn.outputStream.write(body.toString().toByteArray())

                if (conn.responseCode == 201) {
                    val response = JSONObject(conn.inputStream.bufferedReader().readText())
                    val token = response.getString("token")
                    val userId = response.getString("user_id")
                    val refreshToken = response.getString("refresh_token")

                    parentFragmentManager.beginTransaction()
                        .replace(R.id.fragment_container, ProfileSetupFragment.newInstance(token, userId, refreshToken))
                        .commit()
                } else {
                    val error = JSONObject(conn.errorStream.bufferedReader().readText())
                    Toast.makeText(requireContext(), error.getJSONObject("error").getString("message"), Toast.LENGTH_SHORT).show()
                }
                conn.disconnect()
            } catch (e: Exception) {
                Toast.makeText(requireContext(), "Verification failed: ${e.message}", Toast.LENGTH_SHORT).show()
            }
        }
    }
}
