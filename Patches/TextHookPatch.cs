using HarmonyLib;

namespace SuzerainUnbound;

public enum TextHookMode { disabled, lunaTranslator, clipboard, both }

// With Skip Read Text on, OnConversationLine calls OnContinue itself for lines you have already
// read. A player pressing continue reaches OnContinue too, but never from inside a line.
[HarmonyPatch(typeof(ConversationHandler), "OnContinue")]
public class TextHookAutoAdvancePatch
{
    static void Prefix()
    {
        if (TextHookController._processingLine)
        {
            TextHookController._autoAdvancing = true;
        }
    }
}

[HarmonyPatch(typeof(ConversationHandler), "OnConversationLine")]
public class TextHookPatch
{
    static void Prefix()
    {
        TextHookController._processingLine = true;
        TextHookController._autoAdvancing = false;
    }

    static void Postfix(DialogueLine line)
    {
        TextHookController._processingLine = false;

        // Guard: game auto-advanced this line via Skip Read Text
        if (TextHookController._autoAdvancing)
        {
            TextHookController._autoAdvancing = false;
            return;
        }

        TextHookController.HandleLine(line);
    }
}

// Narrations (The Neutral Lens) and the prologue/epilogue have their own handlers.
[HarmonyPatch(typeof(NarrationConversationHandler), "OnConversationLine")]
public class TextHookNarrationPatch
{
    static void Postfix(DialogueLine line) => TextHookController.HandleLine(line);
}

[HarmonyPatch(typeof(PrologueEpilogueConversationHandler), "OnConversationLine")]
public class TextHookPrologueEpiloguePatch
{
    static void Postfix(DialogueLine line) => TextHookController.HandleLine(line);
}
