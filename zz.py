import asyncio
import edge_tts
import tempfile
import os
import pygame

pygame.mixer.init()

VOICE_INDICES = [1,3,7,11,20,21,30,31,32,35,36,37,38,41,44,45,47]

async def speak_with_all_voices():
    """Speak the message with specific English voices."""
    message = "Hey boss! Neko here, what do you want me to do today? I do anything. Just ask!"
    
    # Get all available voices
    all_voices = await edge_tts.list_voices()
    
    # Filter for English voices only
    english_voices = [v for v in all_voices if v.get("Locale", "").startswith("en-")]
    
    # Select only the specified indices
    selected_voices = [english_voices[idx] for idx in VOICE_INDICES if idx < len(english_voices)]
    
    print(f"[Neko] Testing {len(selected_voices)} selected English voices...\n")
    
    for i, voice in enumerate(selected_voices, 1):
        voice_name = voice["Name"]
        language = voice.get("Locale", "Unknown")
        
        print(f"[{i}/{len(VOICE_INDICES)}] Speaking with {voice_name} ({language})...")
        
        try:
            communicate = edge_tts.Communicate(message, voice_name)
            
            # Create temp file for audio
            fd, path = tempfile.mkstemp(suffix=".mp3")
            os.close(fd)
            
            try:
                await communicate.save(path)
                
                # Play audio
                pygame.mixer.music.load(path)
                pygame.mixer.music.play()
                
                # Wait for playback to finish
                while pygame.mixer.music.get_busy():
                    await asyncio.sleep(0.1)
                
                pygame.mixer.music.unload()
                print(f"   ✓ Played with {voice_name}\n")
                
            finally:
                # Cleanup
                if os.path.exists(path):
                    os.remove(path)
                    
        except Exception as e:
            print(f"   ✗ Error with {voice_name}: {e}\n")

if __name__ == "__main__":
    asyncio.run(speak_with_all_voices())
