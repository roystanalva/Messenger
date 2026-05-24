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
import com.securechat.android.ui.chats.ChatsListFragment
import kotlinx.coroutines.launch
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL

class ProfileSetupFragment : Fragment() {
    private var token: String = ""
    private var userId: String = ""
    private var refreshToken: String = ""

    companion object {
        fun newInstance(token: String, userId: String, refreshToken: String) = ProfileSetupFragment().apply {
            arguments = Bundle().apply {
                putString("token", token)
                putString("user_id", userId)
                putString("refresh_token", refreshToken)
            }
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        arguments?.let {
            token = it.getString("token") ?: ""
            userId = it.getString("user_id") ?: ""
            refreshToken = it.getString("refresh_token") ?: ""
        }
    }

    override fun onCreateView(inflater: LayoutInflater, container: ViewGroup?, savedInstanceState: Bundle?): View? {
        val view = inflater.inflate(R.layout.fragment_profile_setup, container, false)
        val nameInput = view.findViewById<TextInputEditText>(R.id.name_input)
        val statusInput = view.findViewById<TextInputEditText>(R.id.status_input)

        view.findViewById<View>(R.id.continue_button).setOnClickListener {
            val name = nameInput.text?.toString()?.trim()
            if (name.isNullOrEmpty()) {
                nameInput.error = "Name is required"
                return@setOnClickListener
            }
            updateProfile(name, statusInput.text?.toString()?.trim() ?: "")
        }

        return view
    }

    private fun updateProfile(name: String, status: String) {
        lifecycleScope.launch {
            try {
                val url = URL("https://api.securechat.io/v1/profile")
                val conn = url.openConnection() as HttpURLConnection
                conn.requestMethod = "PATCH"
                conn.setRequestProperty("Authorization", "Bearer $token")
                conn.setRequestProperty("Content-Type", "application/json")
                conn.doOutput = true

                val body = JSONObject().apply {
                    put("name", name)
                    put("status", status)
                }
                conn.outputStream.write(body.toString().toByteArray())

                if (conn.responseCode == 200) {
                    parentFragmentManager.beginTransaction()
                        .replace(R.id.fragment_container, ChatsListFragment())
                        .commit()
                }
                conn.disconnect()
            } catch (e: Exception) {
                Toast.makeText(requireContext(), "Failed to save profile", Toast.LENGTH_SHORT).show()
            }
        }
    }
}
