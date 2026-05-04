import java.util.regex.Pattern;

public class ContactValidator {
    private static final Pattern IPV4 = Pattern.compile(
            "^((25[0-5]|2[0-4]\\d|1\\d\\d|[1-9]?\\d)\\.){3}" +
            "(25[0-5]|2[0-4]\\d|1\\d\\d|[1-9]?\\d)$"
    );

    private static final Pattern PHONE = Pattern.compile(
            "^\\+?[0-9]{7,15}$"
    );

    public static boolean isValidIPv4(String ip) {
        return ip != null && IPV4.matcher(ip).matches();
    }

    public static boolean isValidPhone(String phone) {
        if (phone == null) return false;
        String normalized = phone.replaceAll("[\\s\\-()]", "");
        return PHONE.matcher(normalized).matches();
    }

    public static void main(String[] args) {
        String ip = "66.254.114.234";
        String phone = "+550800727326123";

        System.out.println("IP valid: " + isValidIPv4(ip));
        System.out.println("Phone valid: " + isValidPhone(phone));
    }
}
