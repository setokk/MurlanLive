package org.murlan.live.game.deck;

import org.junit.jupiter.api.Test;
import org.murlan.live.game.GameConstants;

import static org.junit.jupiter.api.Assertions.*;

public class CardCombinationTest {

    @Test
    public void testIsWeakerThan() {
        CardCombination weakerCombination = new CardCombination(Card.FIVE_OF_HEARTS, Card.FIVE_OF_SPADES, Card.FIVE_OF_DIAMONDS);
        CardCombination strongerCombination = new CardCombination(Card.NINE_OF_HEARTS, Card.NINE_OF_SPADES, Card.NINE_OF_CLUBS);
        weakerCombination.setType(CardCombinationType.TRIPLE_CARDS);
        strongerCombination.setType(CardCombinationType.TRIPLE_CARDS);

        assertTrue(weakerCombination.isWeakerThan(strongerCombination));
        assertTrue(strongerCombination.isStrongerThan(weakerCombination));
        assertFalse(strongerCombination.isWeakerThan(weakerCombination));
        assertFalse(weakerCombination.isStrongerThan(strongerCombination));
    }

    @Test
    public void testIsWeakerThan_2() {
        CardCombination weakerCombination = new CardCombination(Card.FOUR_OF_CLUBS, Card.FIVE_OF_SPADES, Card.SIX_OF_DIAMONDS, Card.SEVEN_OF_HEARTS, Card.EIGHT_OF_HEARTS);
        CardCombination strongerCombination = new CardCombination(Card.SIX_OF_DIAMONDS, Card.SEVEN_OF_HEARTS, Card.EIGHT_OF_HEARTS, Card.NINE_OF_HEARTS, Card.TEN_OF_DIAMONDS);
        weakerCombination.setType(CardCombinationType.KOLOR);
        strongerCombination.setType(CardCombinationType.KOLOR);

        assertTrue(weakerCombination.isWeakerThan(strongerCombination));
        assertTrue(strongerCombination.isStrongerThan(weakerCombination));
        assertFalse(strongerCombination.isWeakerThan(weakerCombination));
        assertFalse(weakerCombination.isStrongerThan(strongerCombination));
    }

    @Test
    public void testIsWeakerThan_3() {
        CardCombination kolorOfFive = new CardCombination(Card.FOUR_OF_CLUBS, Card.FIVE_OF_SPADES, Card.SIX_OF_DIAMONDS, Card.SEVEN_OF_HEARTS, Card.EIGHT_OF_HEARTS);
        CardCombination kolorOfSix = new CardCombination(Card.SIX_OF_DIAMONDS, Card.SEVEN_OF_HEARTS, Card.EIGHT_OF_HEARTS, Card.NINE_OF_HEARTS, Card.TEN_OF_DIAMONDS, Card.JACK_OF_DIAMONDS);
        kolorOfFive.setType(CardCombinationType.KOLOR);
        kolorOfSix.setType(CardCombinationType.KOLOR);

        assertFalse(kolorOfFive.isWeakerThan(kolorOfSix)); // Has to be the same number of cards (5 != 6). This means the one of 6 is not really stronger
        assertFalse(kolorOfSix.isWeakerThan(kolorOfFive));
    }

    @Test
    public void testIsWeakerThan_4() {
        CardCombination weakerCombination = new CardCombination(Card.ACE_OF_CLUBS, Card.TWO_OF_HEARTS, Card.THREE_OF_SPADES, Card.FOUR_OF_SPADES, Card.FIVE_OF_DIAMONDS);
        CardCombination strongerCombination = new CardCombination(Card.TWO_OF_HEARTS, Card.THREE_OF_SPADES, Card.FOUR_OF_SPADES, Card.FIVE_OF_DIAMONDS, Card.SIX_OF_SPADES);
        weakerCombination.setType(CardCombinationType.KOLOR);
        strongerCombination.setType(CardCombinationType.KOLOR);

        assertTrue(weakerCombination.isWeakerThan(strongerCombination));
        assertTrue(strongerCombination.isStrongerThan(weakerCombination));
        assertFalse(strongerCombination.isWeakerThan(weakerCombination));
        assertFalse(weakerCombination.isStrongerThan(strongerCombination));
    }

    @Test
    public void testIsWeakerThan_5() {
        CardCombination weakerCombination = new CardCombination(Card.ACE_OF_CLUBS, Card.TWO_OF_HEARTS, Card.THREE_OF_SPADES, Card.FOUR_OF_SPADES, Card.FIVE_OF_DIAMONDS);
        CardCombination strongerCombination = new CardCombination(Card.THREE_OF_SPADES, Card.FOUR_OF_SPADES, Card.FIVE_OF_DIAMONDS, Card.SIX_OF_SPADES, Card.SEVEN_OF_HEARTS);
        weakerCombination.setType(CardCombinationType.KOLOR);
        strongerCombination.setType(CardCombinationType.KOLOR);

        assertTrue(weakerCombination.isWeakerThan(strongerCombination));
        assertTrue(strongerCombination.isStrongerThan(weakerCombination));
        assertFalse(strongerCombination.isWeakerThan(weakerCombination));
        assertFalse(weakerCombination.isStrongerThan(strongerCombination));
    }

    @Test
    public void testIsWeakerThan_6() {
        CardCombination weakerCombination = new CardCombination(Card.TWO_OF_HEARTS, Card.THREE_OF_SPADES, Card.FOUR_OF_SPADES, Card.FIVE_OF_DIAMONDS, Card.SIX_OF_DIAMONDS);
        CardCombination strongerCombination = new CardCombination(Card.THREE_OF_SPADES, Card.FOUR_OF_SPADES, Card.FIVE_OF_DIAMONDS, Card.SIX_OF_SPADES, Card.SEVEN_OF_HEARTS);
        weakerCombination.setType(CardCombinationType.KOLOR);
        strongerCombination.setType(CardCombinationType.KOLOR);

        assertTrue(weakerCombination.isWeakerThan(strongerCombination));
        assertTrue(strongerCombination.isStrongerThan(weakerCombination));
        assertFalse(strongerCombination.isWeakerThan(weakerCombination));
        assertFalse(weakerCombination.isStrongerThan(strongerCombination));
    }

    @Test
    public void testIsWeakerThan_7() {
        CardCombination weakerCombination = new CardCombination(Card.TWO_OF_HEARTS, Card.THREE_OF_HEARTS, Card.FOUR_OF_HEARTS, Card.FIVE_OF_HEARTS, Card.SIX_OF_HEARTS);
        CardCombination strongerCombination = new CardCombination(Card.THREE_OF_SPADES, Card.FOUR_OF_SPADES, Card.FIVE_OF_SPADES, Card.SIX_OF_SPADES, Card.SEVEN_OF_SPADES);
        weakerCombination.setType(CardCombinationType.BOMB_KOLOR);
        strongerCombination.setType(CardCombinationType.BOMB_KOLOR);

        assertTrue(weakerCombination.isWeakerThan(strongerCombination));
        assertTrue(strongerCombination.isStrongerThan(weakerCombination));
        assertFalse(strongerCombination.isWeakerThan(weakerCombination));
        assertFalse(weakerCombination.isStrongerThan(strongerCombination));
    }

    @Test
    public void testIsWeakerThan_8() {
        CardCombination weakerCombination = new CardCombination(Card.EIGHT_OF_CLUBS, Card.NINE_OF_DIAMONDS, Card.TEN_OF_HEARTS, Card.JACK_OF_CLUBS, Card.QUEEN_OF_CLUBS, Card.KING_OF_CLUBS, Card.ACE_OF_CLUBS);
        CardCombination strongerCombination = new CardCombination(Card.NINE_OF_HEARTS, Card.TEN_OF_CLUBS, Card.JACK_OF_HEARTS, Card.QUEEN_OF_SPADES, Card.KING_OF_DIAMONDS, Card.ACE_OF_DIAMONDS, Card.TWO_OF_CLUBS);
        weakerCombination.setType(CardCombinationType.KOLOR);
        strongerCombination.setType(CardCombinationType.KOLOR);

        assertTrue(weakerCombination.isWeakerThan(strongerCombination));
        assertTrue(strongerCombination.isStrongerThan(weakerCombination));
        assertFalse(strongerCombination.isWeakerThan(weakerCombination));
        assertFalse(weakerCombination.isStrongerThan(strongerCombination));
    }

    @Test
    public void testIsWeakerThan_9() {
        CardCombination weakerCombination = new CardCombination(Card.SEVEN_OF_CLUBS, Card.EIGHT_OF_CLUBS, Card.NINE_OF_DIAMONDS, Card.TEN_OF_HEARTS, Card.JACK_OF_CLUBS, Card.QUEEN_OF_CLUBS, Card.KING_OF_CLUBS);
        CardCombination strongerCombination = new CardCombination(Card.EIGHT_OF_CLUBS, Card.NINE_OF_DIAMONDS, Card.TEN_OF_HEARTS, Card.JACK_OF_CLUBS, Card.QUEEN_OF_CLUBS, Card.KING_OF_CLUBS, Card.ACE_OF_CLUBS);
        weakerCombination.setType(CardCombinationType.KOLOR);
        strongerCombination.setType(CardCombinationType.KOLOR);

        assertTrue(weakerCombination.isWeakerThan(strongerCombination));
        assertTrue(strongerCombination.isStrongerThan(weakerCombination));
        assertFalse(strongerCombination.isWeakerThan(weakerCombination));
        assertFalse(weakerCombination.isStrongerThan(strongerCombination));
    }

    @Test
    public void testIsWeakerThan_10() {
        CardCombination weakerCombination = new CardCombination(Card.TWO_OF_HEARTS, Card.THREE_OF_HEARTS, Card.FOUR_OF_HEARTS, Card.FIVE_OF_HEARTS, Card.SIX_OF_HEARTS, Card.SEVEN_OF_CLUBS, Card.EIGHT_OF_HEARTS);
        CardCombination strongerCombination = new CardCombination(Card.EIGHT_OF_CLUBS, Card.NINE_OF_DIAMONDS, Card.TEN_OF_HEARTS, Card.JACK_OF_CLUBS, Card.QUEEN_OF_CLUBS, Card.KING_OF_CLUBS, Card.ACE_OF_CLUBS);
        weakerCombination.setType(CardCombinationType.KOLOR);
        strongerCombination.setType(CardCombinationType.KOLOR);

        assertTrue(weakerCombination.isWeakerThan(strongerCombination));
        assertTrue(strongerCombination.isStrongerThan(weakerCombination));
        assertFalse(strongerCombination.isWeakerThan(weakerCombination));
        assertFalse(weakerCombination.isStrongerThan(strongerCombination));
    }

    @Test
    public void testEmptyCardCombination() {
        CardCombination cardCombination = new CardCombination(Card.EIGHT_OF_HEARTS);
        cardCombination.setType(CardCombinationType.SINGLE_CARD);
        assertFalse((GameConstants.EMPTY_CARD_COMBINATION.isEqualStrength(cardCombination) || GameConstants.EMPTY_CARD_COMBINATION.isStrongerThan(cardCombination)));
    }

    @Test
    public void testEmptyCardCombination_2() {
        CardCombination cardCombination = new CardCombination(Card.FIVE_OF_CLUBS, Card.FIVE_OF_DIAMONDS);
        cardCombination.setType(CardCombinationType.DOUBLE_CARDS);
        assertFalse((GameConstants.EMPTY_CARD_COMBINATION.isEqualStrength(cardCombination) || GameConstants.EMPTY_CARD_COMBINATION.isStrongerThan(cardCombination)));
    }

    @Test
    public void testEmptyCardCombination_3() {
        CardCombination cardCombination = new CardCombination(Card.TWO_OF_CLUBS, Card.TWO_OF_DIAMONDS, Card.TWO_OF_SPADES);
        cardCombination.setType(CardCombinationType.TRIPLE_CARDS);
        assertFalse((GameConstants.EMPTY_CARD_COMBINATION.isEqualStrength(cardCombination) || GameConstants.EMPTY_CARD_COMBINATION.isStrongerThan(cardCombination)));
    }

    @Test
    public void testEmptyCardCombination_4() {
        CardCombination cardCombination = new CardCombination(Card.EIGHT_OF_HEARTS);
        cardCombination.setType(CardCombinationType.BOMB);
        assertFalse((GameConstants.EMPTY_CARD_COMBINATION.isEqualStrength(cardCombination) || GameConstants.EMPTY_CARD_COMBINATION.isStrongerThan(cardCombination)));
    }

    @Test
    public void testEmptyCardCombination_5() {
        CardCombination cardCombination = new CardCombination(Card.SIX_OF_DIAMONDS, Card.SEVEN_OF_HEARTS, Card.EIGHT_OF_HEARTS, Card.NINE_OF_HEARTS, Card.TEN_OF_DIAMONDS);
        cardCombination.setType(CardCombinationType.KOLOR);
        assertFalse((GameConstants.EMPTY_CARD_COMBINATION.isEqualStrength(cardCombination) || GameConstants.EMPTY_CARD_COMBINATION.isStrongerThan(cardCombination)));
    }

    @Test
    public void testEmptyCardCombination_6() {
        CardCombination cardCombination = new CardCombination(Card.TWO_OF_HEARTS, Card.THREE_OF_HEARTS, Card.FOUR_OF_HEARTS, Card.FIVE_OF_HEARTS, Card.SIX_OF_HEARTS);
        cardCombination.setType(CardCombinationType.BOMB_KOLOR);
        assertFalse((GameConstants.EMPTY_CARD_COMBINATION.isEqualStrength(cardCombination) || GameConstants.EMPTY_CARD_COMBINATION.isStrongerThan(cardCombination)));
    }
}