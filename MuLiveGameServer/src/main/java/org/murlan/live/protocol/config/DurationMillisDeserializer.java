package org.murlan.live.protocol.config;

import com.fasterxml.jackson.core.JsonParser;
import com.fasterxml.jackson.core.JsonToken;
import com.fasterxml.jackson.databind.DeserializationContext;
import com.fasterxml.jackson.databind.JsonDeserializer;
import com.fasterxml.jackson.databind.JsonMappingException;

import java.io.IOException;
import java.util.Locale;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

public class DurationMillisDeserializer extends JsonDeserializer<Long> {
    private static final Pattern PATTERN = Pattern.compile("^(\\d+)\\s*(ms|s|m|h|d)?$", Pattern.CASE_INSENSITIVE);

    @Override
    public Long deserialize(JsonParser parser, DeserializationContext context) throws IOException {
        if (parser.currentToken() == JsonToken.VALUE_NUMBER_INT) {
            return parser.getLongValue();
        }

        String value = parser.getText().trim();
        Matcher matcher = PATTERN.matcher(value);
        if (!matcher.matches()) {
            throw JsonMappingException.from(
                    parser,
                    "Invalid duration '" + value
                            + "'. Expected a number followed by ms, s, m, h, or d."
            );
        }

        long amount;
        try {
            amount = Long.parseLong(matcher.group(1));
        } catch (NumberFormatException e) {
            throw JsonMappingException.from(parser, "Duration value is too large", e);
        }

        String unit = matcher.group(2);
        long multiplier = 1;
        if (unit != null) {
            switch (unit.toLowerCase(Locale.ROOT)) {
                case "ms":
                    break;
                case "s":
                    multiplier = 1_000;
                    break;
                case "m":
                    multiplier = 60_000;
                    break;
                case "h":
                    multiplier = 3_600_000;
                    break;
                case "d":
                    multiplier = 86_400_000;
                    break;
            }
        }

        try {
            return Math.multiplyExact(amount, multiplier);
        } catch (ArithmeticException e) {
            throw JsonMappingException.from(parser, "Duration overflows milliseconds", e);
        }
    }
}