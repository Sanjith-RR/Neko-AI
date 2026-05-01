import asyncio
import edge_tts

async def list_v():
    voices = await edge_tts.list_voices()
    english = [v for v in voices if v.get('Locale', '').startswith('en-')]
    indices = [1,3,7,11,20,21,30,31,32,35,36,37,38,41,44,45,47]
    selected = [english[i] for i in indices if i < len(english)]
    for v in selected:
        print(v['Name'])

if __name__ == "__main__":
    asyncio.run(list_v())
