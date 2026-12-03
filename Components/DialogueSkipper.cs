using System;
using UnityEngine;
using UnityEngine.InputSystem;

namespace SuzerainUnbound;

public class DialogueSkipper : MonoBehaviour
{
    public DialogueSkipper(IntPtr ptr) : base(ptr) { }

    // Minimum time between two skipped lines.
    private const float AdvanceInterval = 0.15f;

    // OnContinue waits twice this long (the "Continue" click animation) before it advances.
    private const float ClickAnimationDuration = 0.05f;

    // How long to hold off after a center panel finishes its hide animation. See Update().
    private const float PanelSettleDelay = 0.25f;

    // If a pending continue hasn't resolved by now, its coroutine was killed; start a new one.
    private const float PendingContinueTimeout = 2f;

    private float _nextAdvanceTime = 0f;
    private float _panelSettledTime = 0f;
    private float _pendingExpiresTime = 0f;

    void Update()
    {
        if (!VeinsRuntimeManager.IsDialogueActive)
        {
            return;
        }

        Panels panels = Panels.Instance;
        if (panels == null)
        {
            return;
        }

        // Panels that take over a conversation (decisions, budget meetings, decrees, assignments)
        // stop "showing" as soon as you confirm, but only apply the result once their hide
        // animation has played and one more frame has passed. Advancing inside that window walks
        // the conversation past its decision branch, and characters react to the choice you didn't
        // make. Tracked even while the key is up, in case it is pressed mid-window.
        if (panels.isCenterPanelAnimationPlaying)
        {
            _panelSettledTime = Time.time + PanelSettleDelay;
            return;
        }

        if (Keyboard.current == null || !Keyboard.current[InputHelper.ToInputKey(Plugin.SkipKey.Value)].isPressed)
        {
            return;
        }

        if (Time.time < _nextAdvanceTime || Time.time < _panelSettledTime)
        {
            return;
        }

        if (panels.IsAnyCenterPanelOtherThanConversationPanelShowing() || panels.IsAnyFollowUpTransitionInProgress())
        {
            return;
        }

        ConversationPanel conversationPanel = panels.ConversationPanel;
        if (conversationPanel == null)
        {
            return;
        }

        // Narrations and the prologue/epilogue use their own handlers, which advance by themselves
        // until there is a choice to make, so there is nothing to skip there.
        ConversationHandler handler = conversationPanel.conversationHandler;
        if (handler == null || !handler.IsInConversation() || handler.responsesAreShown)
        {
            return;
        }

        // Calling OnContinue again restarts its wait, so let a pending one finish first.
        if (handler.continueCoroutine != null && Time.time < _pendingExpiresTime)
        {
            return;
        }

        Continue(handler);
        _nextAdvanceTime = Time.time + AdvanceInterval;
        _pendingExpiresTime = Time.time + PendingContinueTimeout;

        StrangeRanks.IncrementStrangeStat(Plugin.SkippedDialogueCount, "Dialogue Skipper");
    }

    // Goes through the game's own OnContinue rather than VeinsRuntimeManager.Continue(), because
    // the former re-checks for open panels both before and after its wait.
    private static void Continue(ConversationHandler handler)
    {
        AnimationSettings clickAnimation = handler.continueTextScale;
        if (clickAnimation == null)
        {
            handler.OnContinue();
            return;
        }

        // The coroutine reads the duration synchronously when it starts, so a shorter one only
        // has to be in place for the length of this call.
        float originalDuration = clickAnimation.duration;
        clickAnimation.duration = Mathf.Min(originalDuration, ClickAnimationDuration);
        try
        {
            handler.OnContinue();
        }
        finally
        {
            clickAnimation.duration = originalDuration;
        }
    }
}
