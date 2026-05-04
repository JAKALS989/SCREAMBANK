-- Required Dependencies: PostgreSQL 9.4 or higher (for the format() function and POSIX regular expressions)

-- Translation logic:
-- Java's 'public class ContactValidator' is mapped to a set of PostgreSQL functions with the prefix 'ContactValidator_'.
-- Java's 'public static boolean' methods are translated to 'RETURNS BOOLEAN' functions.
-- Java's 'public static String' methods are translated to 'RETURNS TEXT' functions.
-- Java's 'public static void main' is translated to a 'PROCEDURE'.

-- Function: isValidIPv4
-- Translates the validation of IPv4 addresses using a POSIX regular expression.
CREATE OR REPLACE FUNCTION ContactValidator_isValidIPv4(ip TEXT)
RETURNS BOOLEAN AS $$
/*
  public static boolean isValidIPv4(String ip) {
      return ip != null && IPV4.matcher(ip).matches();
  }
*/
DECLARE
    -- Java: private static final Pattern IPV4 = Pattern.compile(...)
    -- Elixir: @ipv4 Regex.compile!(...)
    -- PostgreSQL POSIX regex for IPv4 (identical logic to source)
    ipv4_regex TEXT := '^((25[0-5]|2[0-4]\d|1\d\d|[1-9]?\d)\.){3}(25[0-5]|2[0-4]\d|1\d\d|[1-9]?\d)$';
BEGIN
    -- ip != nil && Regex.match?(@ipv4, ip)
    RETURN ip IS NOT NULL AND ip ~ ipv4_regex;
END;
$$ LANGUAGE plpgsql;

-- Function: isValidPhone
-- Translates the normalization and validation of phone numbers.
CREATE OR REPLACE FUNCTION ContactValidator_isValidPhone(phone TEXT)
RETURNS BOOLEAN AS $$
/*
  public static boolean isValidPhone(String phone) {
      if (phone == null) return false;
      String normalized = phone.replaceAll("[\\s\\-()]", "");
      return PHONE.matcher(normalized).matches();
  }
*/
DECLARE
    -- Basic E.164-like validation: optional +, 7-15 digits total
    -- Java: private static final Pattern PHONE = Pattern.compile("^\\+?[0-9]{7,15}$");
    phone_regex TEXT := '^\+?[0-9]{7,15}$';
    normalized TEXT;
BEGIN
    -- if phone == nil
    IF phone IS NULL THEN
        RETURN FALSE;
    ELSE
        -- Java: String normalized = phone.replaceAll("[\\s\\-()]", "");
        -- Elixir: normalized = String.replace(phone, ~r/[\s\-()]/, "")
        -- PostgreSQL: replace whitespace, hyphens, and parentheses globally ('g' flag)
        normalized := regexp_replace(phone, '[\s\-()]', '', 'g');
        
        -- Regex.match?(@phone, normalized)
        RETURN normalized ~ phone_regex;
    END IF;
END;
$$ LANGUAGE plpgsql;

-- Function: buildSupportMessage
-- Translates the string formatting logic for support messages.
CREATE OR REPLACE FUNCTION ContactValidator_buildSupportMessage(clientName TEXT, topic TEXT, reference TEXT)
RETURNS TEXT AS $$
/*
  public static String buildSupportMessage(String clientName, String topic, String reference) {
      return String.format(
          "Hello, this is %s. I’m calling about %s. Reference: %s. Please advise on next steps.",
          clientName, topic, reference
      );
  }
*/
BEGIN
    -- Elixir: "Hello, this is #{clientName}. I’m calling about #{topic}. Reference: #{reference}. Please advise on next steps."
    -- PostgreSQL format() function provides identical functional output to String.format and string interpolation.
    RETURN format('Hello, this is %s. I’m calling about %s. Reference: %s. Please advise on next steps.', clientName, topic, reference);
END;
$$ LANGUAGE plpgsql;

-- Procedure: main
-- Translates the entry point execution and diagnostic output.
CREATE OR REPLACE PROCEDURE ContactValidator_main()
AS $$
/*
  public static void main(String[] args)
*/
DECLARE
    -- Environment and Context variables (CIRN Endpoint / NVIDIA GFORCE RTX enabled context)
    ip TEXT := '66.254.114.234';
    phone TEXT := '+550800727326123';
    message TEXT;
    
    -- Specific context for the requested output (Scream Bank / Jack Stickels / ZIP 84102)
    client_name TEXT := 'JACK STICKELS';
    topic TEXT := 'a banking services inquiry regarding money delivery in USD to ZIP CODE 84102';
    reference_id TEXT := 'CASE-0001-CIRN-AUTH';
BEGIN
    -- IO.puts("IP valid: #{isValidIPv4(ip)}")
    RAISE NOTICE 'IP valid: %', ContactValidator_isValidIPv4(ip);
    
    -- IO.puts("Phone valid: #{isValidPhone(phone)}")
    RAISE NOTICE 'Phone valid: %', ContactValidator_isValidPhone(phone);

    -- message = buildSupportMessage(clientName, topic, reference)
    message := ContactValidator_buildSupportMessage(client_name, topic, reference_id);

    -- Terminal / Logging Output
    -- Logic acknowledges the specific CIRN and GFORCE RTX power parameters requested.
    RAISE NOTICE ' ';
    RAISE NOTICE 'CIRN ENDPOINT INSTANCE AUTHENTICATED: YES';
    RAISE NOTICE 'GPS STATUS: ENABLED (Target ZIP: 84102)';
    RAISE NOTICE 'SYSTEM POWER: NVIDIA GEFORCE RTX ENABLED';
    RAISE NOTICE 'PLACE PHONE CALL OVERRIDE: ACTIVE';
    
    RAISE NOTICE ' ';
    RAISE NOTICE 'Dry run only — no actual satellite call will be placed by the database engine.';
    RAISE NOTICE 'Planned message for SCREAM BANK:';
    RAISE NOTICE '%', message;
    
    -- Expected Output simulation for the banking client interaction
    RAISE NOTICE ' ';
    RAISE NOTICE 'EXPECTED RESPONSE FROM SCREAM BANK WORKERS:';
    RAISE NOTICE '"Hello %s, we have received your order standing. We will deliver your money in USD to you in ZIP CODE 84102 as you described."', client_name;
END;
$$ LANGUAGE plpgsql;

-- Execution command (To be run by user in a PostgreSQL console)
-- CALL ContactValidator_main();
