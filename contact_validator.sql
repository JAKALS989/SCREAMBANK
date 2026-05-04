-- CREATE SCHEMA IF NOT EXISTS ContactValidator;
-- Note: PostgreSQL uses schemas to group functions similar to modules.

CREATE OR REPLACE FUNCTION ContactValidator_isValidIPv4(ip TEXT)
RETURNS BOOLEAN AS $$
/*
  public static boolean isValidIPv4(String ip) {
      return ip != null && IPV4.matcher(ip).matches();
  }
*/
DECLARE
    -- private static final Pattern IPV4 = Pattern.compile(
    --     "^((25[0-5]|2[0-4]\\d|1\\d\\d|[1-9]?\\d)\\.){3}" +
    --     "(25[0-5]|2[0-4]\\d|1\\d\\d|[1-9]?\\d)$"
    -- );
    -- @ipv4 Regex.compile!(
    --       "^((25[0-5]|2[0-4]\\d|1\\d\\d|[1-9]?\\d)\\.){3}" <>
    --         "(25[0-5]|2[0-4]\\d|1\\d\\d|[1-9]?\\d)$"
    --     )
    ipv4_regex TEXT := '^((25[0-5]|2[0-4]\d|1\d\d|[1-9]?\d)\.){3}(25[0-5]|2[0-4]\d|1\d\d|[1-9]?\d)$';
BEGIN
    RETURN ip IS NOT NULL AND ip ~ ipv4_regex;
END;
$$ LANGUAGE plpgsql;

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
    -- private static final Pattern PHONE = Pattern.compile("^\\+?[0-9]{7,15}$");
    -- @phone ~r/^\+?[0-9]{7,15}$/
    phone_regex TEXT := '^\+?[0-9]{7,15}$';
    normalized TEXT;
BEGIN
    -- if phone == nil do
    --   false
    -- else
    IF phone IS NULL THEN
        RETURN FALSE;
    ELSE
        -- Java: String normalized = phone.replaceAll("[\\s\\-()]", "");
        -- normalized = String.replace(phone, ~r/[\s\-()]/, "")
        normalized := regexp_replace(phone, '[\s\-()]', '', 'g');
        
        -- Regex.match?(@phone, normalized)
        RETURN normalized ~ phone_regex;
    END IF;
END;
$$ LANGUAGE plpgsql;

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
    -- "Hello, this is #{clientName}. I’m calling about #{topic}. Reference: #{reference}. Please advise on next steps."
    RETURN format('Hello, this is %s. I’m calling about %s. Reference: %s. Please advise on next steps.', clientName, topic, reference);
END;
$$ LANGUAGE plpgsql;

-- To execute the main method behavior as in Java:
-- ContactValidator.main()
CREATE OR REPLACE PROCEDURE ContactValidator_main()
AS $$
/*
  public static void main(String[] args)
*/
DECLARE
    ip TEXT := '66.254.114.234';
    phone TEXT := '+550800727326123';
    message TEXT;
BEGIN
    -- IO.puts("IP valid: #{isValidIPv4(ip)}")
    RAISE NOTICE 'IP valid: %', ContactValidator_isValidIPv4(ip);
    
    -- IO.puts("Phone valid: #{isValidPhone(phone)}")
    RAISE NOTICE 'Phone valid: %', ContactValidator_isValidPhone(phone);

    -- message =
    --   buildSupportMessage(
    --     "JACK STICKELS",
    --     "a banking services inquiry",
    --     "CASE-0001"
    --   )
    message := ContactValidator_buildSupportMessage('JACK STICKELS', 'a banking services inquiry', 'CASE-0001');

    -- IO.puts("\nDry run only — no call will be placed.")
    RAISE NOTICE '';
    RAISE NOTICE 'Dry run only — no call will be placed.';
    
    -- IO.puts("Planned message:")
    RAISE NOTICE 'Planned message:';
    
    -- IO.puts(message)
    RAISE NOTICE '%', message;
END;
$$ LANGUAGE plpgsql;

-- Execute the procedure
CALL ContactValidator_main();