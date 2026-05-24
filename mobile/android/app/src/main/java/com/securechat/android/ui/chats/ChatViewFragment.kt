package com.securechat.android.ui.chats

import android.os.Bundle
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import androidx.fragment.app.Fragment
import androidx.recyclerview.widget.LinearLayoutManager
import androidx.recyclerview.widget.RecyclerView
import com.securechat.android.R
import com.securechat.android.data.model.Message
import com.securechat.android.data.repository.MessageRepository

class ChatViewFragment : Fragment() {
    private var chatId: String = ""
    private var chatName: String = ""
    private lateinit var recyclerView: RecyclerView
    private lateinit var repository: MessageRepository

    companion object {
        fun newInstance(chatId: String, chatName: String) = ChatViewFragment().apply {
            arguments = Bundle().apply {
                putString("chat_id", chatId)
                putString("chat_name", chatName)
            }
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        arguments?.let {
            chatId = it.getString("chat_id") ?: ""
            chatName = it.getString("chat_name") ?: "Chat"
        }
        repository = MessageRepository("https://api.securechat.io/v1") { null }
    }

    override fun onCreateView(inflater: LayoutInflater, container: ViewGroup?, savedInstanceState: Bundle?): View? {
        val view = inflater.inflate(R.layout.fragment_chat_view, container, false)
        recyclerView = view.findViewById(R.id.messages_recycler_view)
        recyclerView.layoutManager = LinearLayoutManager(requireContext()).apply {
            stackFromEnd = true
        }

        val messages = repository.getMessages(chatId)
        recyclerView.adapter = MessageAdapter(messages.toMutableList())

        return view
    }
}

class MessageAdapter(
    private var messages: MutableList<Message>
) : RecyclerView.Adapter<MessageAdapter.MessageViewHolder>() {

    class MessageViewHolder(view: View) : RecyclerView.ViewHolder(view)

    override fun onCreateViewHolder(parent: ViewGroup, viewType: Int): MessageViewHolder {
        val view = LayoutInflater.from(parent.context)
            .inflate(android.R.layout.simple_list_item_1, parent, false)
        return MessageViewHolder(view)
    }

    override fun onBindViewHolder(holder: MessageViewHolder, position: Int) {
        val message = messages[position]
    }

    override fun getItemCount(): Int = messages.size
}
