# HOW TO
# -------------------------------------------------------------------------
# To send message, just put "the text" into global variable telegramMessage
# in Netwatch or other scipts (see below).
#
# :global telegramMessage "WAN1 is DOWN!";
# /system script run "sendTelegram";
# -------------------------------------------------------------------------
#
# --- TELEGRAM-CONFIG ---
:local botToken "YOUR_TELEGRAM_TOKEN"
:local chatID "-000-CHAT-ID"
:local url "https://api.telegram.org/bot$botToken/sendMessage"

# --- TELEGRAM-Message ---
:global telegramMessage
:local encodedText

:if ([:len $telegramMessage] > 0) do={

  :do {
    :set encodedText [:convert $telegramMessage to=url]
  } on-error={ 
    :set encodedText $telegramMessage 
  }

  :local fullUrl "$url\?chat_id=$chatID&text=$encodedText&parse_mode=html"

  :do {
    /tool fetch url=$fullUrl keep-result=no
  } on-error={
    :log info "Can not send Telegram message!"
  }

  :set telegramMessage ""
}
