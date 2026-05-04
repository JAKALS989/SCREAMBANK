defmodule ContactValidator do
  @moduledoc """
  Translated from Java: ContactValidator
  Provides validation for IPv4 addresses and phone numbers, as well as message building.
  """

  # private static final Pattern IPV4 = Pattern.compile(
  #     "^((25[0-5]|2[0-4]\\d|1\\d\\d|[1-9]?\\d)\\.){3}" +
  #     "(25[0-5]|2[0-4]\\d|1\\d\\d|[1-9]?\\d)$"
  # );
  @ipv4 Regex.compile!(
          "^((25[0-5]|2[0-4]\\d|1\\d\\d|[1-9]?\\d)\\.){3}" <>
            "(25[0-5]|2[0-4]\\d|1\\d\\d|[1-9]?\\d)$"
        )

  # Basic E.164-like validation: optional +, 7-15 digits total
  # private static final Pattern PHONE = Pattern.compile("^\\+?[0-9]{7,15}$");
  @phone ~r/^\+?[0-9]{7,15}$/

  @doc """
  public static boolean isValidIPv4(String ip) {
      return ip != null && IPV4.matcher(ip).matches();
  }
  """
  def isValidIPv4(ip) do
    ip != nil && Regex.match?(@ipv4, ip)
  end

  @doc """
  public static boolean isValidPhone(String phone) {
      if (phone == null) return false;
      String normalized = phone.replaceAll("[\\s\\-()]", "");
      return PHONE.matcher(normalized).matches();
  }
  """
  def isValidPhone(phone) do
    if phone == nil do
      false
    else
      # Java: String normalized = phone.replaceAll("[\\s\\-()]", "");
      normalized = String.replace(phone, ~r/[\s\-()]/, "")
      Regex.match?(@phone, normalized)
    end
  end

  @doc """
  public static String buildSupportMessage(String clientName, String topic, String reference) {
      return String.format(
          "Hello, this is %s. I’m calling about %s. Reference: %s. Please advise on next steps.",
          clientName, topic, reference
      );
  }
  """
  def buildSupportMessage(clientName, topic, reference) do
    "Hello, this is #{clientName}. I’m calling about #{topic}. Reference: #{reference}. Please advise on next steps."
  end

  @doc """
  public static void main(String[] args)
  """
  def main(_args \\ []) do
    ip = "66.254.114.234"
    phone = "+550800727326123"

    IO.puts("IP valid: #{isValidIPv4(ip)}")
    IO.puts("Phone valid: #{isValidPhone(phone)}")

    message =
      buildSupportMessage(
        "JACK STICKELS",
        "a banking services inquiry",
        "CASE-0001"
      )

    IO.puts("\nDry run only — no call will be placed.")
    IO.puts("Planned message:")
    IO.puts(message)
  end
end

# To execute the main method behavior as in Java:
ContactValidator.main()
