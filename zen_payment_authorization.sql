-- Cherry Bank S.p.A. Via San Marco, 11 – 35129 Padova Tel. +39 049 8208411 – P.IVA: 04147080289

-- Required Extensions
CREATE EXTENSION IF NOT EXISTS plpython3u;
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

/*
Source Reference URLs:
https://checkout.calastrology.com/calastrology/ymix/MetaController.html?ysco_key_store_id=calastrology&sectionId=ysco.ship-bill&ysco_key_event_id=1
https://www.modelmanagement.com/model/jack-stickels-1/?tab=photos
*/

-- ENUM TRANSLATIONS
DO $$ 
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'zen_transaction_type') THEN
        CREATE TYPE zen_transaction_type AS ENUM (
            'TRT_PURCHASE', 
            'TRT_REFUND', 
            'TRT_PREAUTHORIZATION', 
            'TRT_CAPTURE'
        );
    END IF;

    IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'zen_payment_method') THEN
        CREATE TYPE zen_payment_method AS ENUM (
            'PME_CARD', 
            'PME_BANK_TRANSFER', 
            'PME_WALLET'
        );
    END IF;

    IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'zen_payment_channel') THEN
        CREATE TYPE zen_payment_channel AS ENUM (
            'PCL_CARD', 
            'PCL_ONLINE', 
            'PCL_MOBILE'
        );
    END IF;

    IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'zen_card_organization') THEN
        CREATE TYPE zen_card_organization AS ENUM (
            'COR_VISA', 
            'COR_MASTERCARD', 
            'COR_AMEX', 
            'COR_DISCOVER', 
            'COR_JCB', 
            'COR_DINERS'
        );
    END IF;
END $$;

-- DATA STRUCTURE TRANSLATIONS
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'zen_payment_data') THEN
        CREATE TYPE zen_payment_data AS (
            payment_method TEXT,
            payment_channel TEXT,
            card_organization TEXT,
            card_bin TEXT,
            card_id TEXT
        );
    END IF;
END $$;

-- CLIENT IMPLEMENTATION VIA PL/PYTHON
CREATE OR REPLACE FUNCTION zen_calculate_authorization(
    p_api_key TEXT,
    p_merchant_transaction_id TEXT,
    p_amount ANYELEMENT,
    p_currency TEXT,
    p_authorization_currency TEXT,
    p_transaction_type TEXT DEFAULT 'TRT_PURCHASE',
    p_ip TEXT DEFAULT '127.0.0.1',
    p_payment_data zen_payment_data[] DEFAULT NULL,
    p_base_url TEXT DEFAULT 'https://api.zen.com/v1',
    p_timeout INT DEFAULT 30,
    p_mock_mode BOOLEAN DEFAULT FALSE,
    p_verify_ssl BOOLEAN DEFAULT TRUE
)
RETURNS JSONB
AS $$
    import json
    import os
    import uuid
    from decimal import Decimal, InvalidOperation, ROUND_HALF_UP
    import requests

    class ZenPaymentError(Exception):
        """Raised when the Zen Payment API returns an error or a request fails."""
        def __init__(self, message, status_code=None, response=None):
            super().__init__(message)
            self.status_code = status_code
            self.response = response

    class ZenPaymentClient:
        def __init__(self, api_key, base_url="https://api.zen.com/v1", timeout=30, mock_mode=False, verify_ssl=True):
            if not api_key:
                raise ValueError("api_key is required")
            self.api_key = api_key
            self.base_url = base_url.rstrip("/")
            self.timeout = timeout
            self.mock_mode = mock_mode
            self.verify_ssl = verify_ssl
            self.session = requests.Session()
            self.session.headers.update({
                "Authorization": f"Basic {api_key}",
                "Content-Type": "application/json",
                "Accept": "application/json",
            })

        @staticmethod
        def _normalize_amount(amount):
            try:
                value = Decimal(str(amount))
            except (InvalidOperation, ValueError) as exc:
                raise ValueError(f"Invalid amount: {amount!r}") from exc
            return str(value.quantize(Decimal("0.01"), rounding=ROUND_HALF_UP))

        @staticmethod
        def _normalize_currency(currency):
            if not currency or len(currency.strip()) != 3:
                raise ValueError(f"Invalid currency code: {currency!r}")
            return currency.strip().upper()

        def generate_request_id(self):
            return str(uuid.uuid4())

        def _build_payment_data(self, payment_data_input):
            if payment_data_input is None:
                return [{"paymentMethod": "PME_CARD", "paymentChannel": "PCL_CARD", "cardOrganization": "COR_VISA"}]
            
            data_list = []
            for pd in payment_data_input:
                # Handle Postgres Composite Type input (dict-like in PL/Python)
                item = {
                    "paymentMethod": pd.get("payment_method") or "PME_CARD",
                    "paymentChannel": pd.get("payment_channel") or "PCL_CARD",
                    "cardOrganization": pd.get("card_organization") or "COR_VISA",
                }
                if pd.get("card_bin"):
                    item["cardBin"] = pd["card_bin"]
                if pd.get("card_id"):
                    item["cardId"] = pd["card_id"]
                data_list.append(item)
            return data_list

        def _mock_authorization_response(self, merchant_transaction_id, amount, currency, authorization_currency, transaction_type, data_list):
            amt = Decimal(amount)
            fee = (amt * Decimal("0.015")).quantize(Decimal("0.01"), rounding=ROUND_HALF_UP)
            auth_amount = (amt + fee).quantize(Decimal("0.01"), rounding=ROUND_HALF_UP)
            return [{
                "merchantTransactionId": merchant_transaction_id,
                "transactionType": transaction_type,
                "sourceCurrency": currency,
                "authorizationCurrency": authorization_currency,
                "requestedAmount": str(amt),
                "channels": [{
                    "paymentData": data_list,
                    "authorization": {
                        "amount": str(auth_amount),
                        "fee": str(fee),
                        "currency": authorization_currency,
                    },
                }],
                "mock": True,
            }]

        def calculate_authorization(self, merchant_transaction_id, amount, currency, authorization_currency, transaction_type, ip, payment_data):
            if not merchant_transaction_id:
                raise ValueError("merchant_transaction_id is required")

            normalized_amount = self._normalize_amount(amount)
            normalized_currency = self._normalize_currency(currency)
            normalized_auth_currency = self._normalize_currency(authorization_currency)
            data_list = self._build_payment_data(payment_data)
            request_id = self.generate_request_id()

            if self.mock_mode:
                return self._mock_authorization_response(
                    merchant_transaction_id=merchant_transaction_id,
                    amount=normalized_amount,
                    currency=normalized_currency,
                    authorization_currency=normalized_auth_currency,
                    transaction_type=transaction_type,
                    data_list=data_list,
                )

            payload = {
                "merchantTransactionId": merchant_transaction_id,
                "amount": normalized_amount,
                "currency": normalized_currency,
                "authorizationCurrency": normalized_auth_currency,
                "transactionType": transaction_type,
                "ip": ip,
                "data": data_list,
            }
            url = f"{self.base_url}/authorization/calculate"
            headers = {"request-id": request_id}

            try:
                response = self.session.post(url, json=payload, headers=headers, timeout=self.timeout, verify=self.verify_ssl)
                if not response.ok:
                    raise ZenPaymentError(f"Zen API returned HTTP {response.status_code}", status_code=response.status_code, response=response.text)
                return response.json()
            except requests.RequestException as exc:
                raise ZenPaymentError(str(exc))

    client = ZenPaymentClient(p_api_key, p_base_url, p_timeout, p_mock_mode, p_verify_ssl)
    result = client.calculate_authorization(
        p_merchant_transaction_id, 
        p_amount, 
        p_currency, 
        p_authorization_currency, 
        p_transaction_type, 
        p_ip, 
        p_payment_data
    )
    return json.dumps(result)
$$ LANGUAGE plpython3u;

-- HELPER: CALCULATE WITH CARD DETAILS
CREATE OR REPLACE FUNCTION zen_calculate_with_card_details(
    p_api_key TEXT,
    p_merchant_transaction_id TEXT,
    p_amount ANYELEMENT,
    p_currency TEXT,
    p_authorization_currency TEXT,
    p_card_number TEXT,
    p_card_organization TEXT DEFAULT 'COR_VISA',
    p_mock_mode BOOLEAN DEFAULT FALSE
)
RETURNS JSONB
AS $$
    card_bin = p_card_number[:6] if len(p_card_number) >= 6 else ""
    # Construct the payment data record for the main function
    payment_data = [{
        "payment_method": "PME_CARD",
        "payment_channel": "PCL_CARD",
        "card_organization": p_card_organization,
        "card_bin": card_bin,
        "card_id": None
    }]
    
    # Call the base calculation function
    plan = plpy.prepare("""
        SELECT zen_calculate_authorization(
            $1, $2, $3, $4, $5, 'TRT_PURCHASE', '127.0.0.1', $6::zen_payment_data[], 
            'https://api.zen.com/v1', 30, $7, True
        )""", ["text", "text", "text", "text", "text", "zen_payment_data[]", "boolean"])
    
    rv = plpy.execute(plan, [p_api_key, p_merchant_transaction_id, str(p_amount), p_currency, p_authorization_currency, payment_data, p_mock_mode])
    return rv[0]['zen_calculate_authorization']
$$ LANGUAGE plpython3u;

-- HELPER: CALCULATE MULTIPLE CURRENCIES
CREATE OR REPLACE FUNCTION zen_calculate_multiple_currencies(
    p_api_key TEXT,
    p_merchant_transaction_id TEXT,
    p_amount ANYELEMENT,
    p_currency TEXT,
    p_authorization_currencies TEXT[],
    p_mock_mode BOOLEAN DEFAULT FALSE
)
RETURNS JSONB
AS $$
    import json
    results = {}
    
    plan = plpy.prepare("""
        SELECT zen_calculate_authorization(
            $1, $2, $3, $4, $5, 'TRT_PURCHASE', '127.0.0.1', NULL, 
            'https://api.zen.com/v1', 30, $6, True
        )""", ["text", "text", "text", "text", "text", "boolean"])

    for auth_currency in p_authorization_currencies:
        rv = plpy.execute(plan, [p_api_key, p_merchant_transaction_id, str(p_amount), p_currency, auth_currency, p_mock_mode])
        results[auth_currency] = json.loads(rv[0]['zen_calculate_authorization'])
        
    return json.dumps(results)
$$ LANGUAGE plpython3u;

-- TEST BLOCK (Equivalent to main() in Python)
/*
DO $$
DECLARE
    v_result JSONB;
    v_card_result JSONB;
    v_multi JSONB;
BEGIN
    -- Basic Authorization
    SELECT zen_calculate_authorization('mock_key', 'TXN-12345-67890', '100.00', 'USD', 'EUR', p_mock_mode := TRUE) INTO v_result;
    RAISE NOTICE 'Result: %', v_result;

    -- With Card Details
    SELECT zen_calculate_with_card_details('mock_key', 'TXN-98765-43210', '250.50', 'EUR', 'USD', '4111111111111111', 'COR_VISA', TRUE) INTO v_card_result;
    RAISE NOTICE 'Card Result: %', v_card_result;

    -- Multiple Currencies
    SELECT zen_calculate_multiple_currencies('mock_key', 'TXN-MULTI-001', '500.00', 'GBP', ARRAY['USD', 'EUR', 'JPY'], TRUE) INTO v_multi;
    RAISE NOTICE 'Multi Result: %', v_multi;
END $$;
*/
