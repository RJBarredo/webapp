# Setup Supabase Edge Functions for Document Processing

## What Changed?
Your app now uses **Supabase Edge Functions** as a secure proxy to call the OpenAI API. This fixes the CORS error you were experiencing.

## Steps to Deploy:

### 1. Set Your OpenAI API Key in Supabase

Go to your Supabase Dashboard:
- Navigate to **Project Settings** → **Edge Functions** → **Secrets**
- Add a new secret:
  - **Name**: `OPENAI_KEY`
  - **Value**: Your OpenAI API key (starts with `sk-...`)

### 2. Deploy the Edge Functions

Open your terminal and run:

```bash
# Login to Supabase (if not already logged in)
npx supabase login

# Link your project (replace with your project reference)
npx supabase link --project-ref YOUR_PROJECT_REF

# Deploy all functions
npx supabase functions deploy generate-summary
npx supabase functions deploy generate-flashcards
npx supabase functions deploy generate-practice-test
```

**OR** deploy all at once:
```bash
npx supabase functions deploy
```

### 3. Test the Functions

After deployment, the functions will be available at:
- `https://YOUR_PROJECT_REF.supabase.co/functions/v1/generate-summary`
- `https://YOUR_PROJECT_REF.supabase.co/functions/v1/generate-flashcards`
- `https://YOUR_PROJECT_REF.supabase.co/functions/v1/generate-practice-test`

### 4. Verify in Your App

1. Run your Flutter web app
2. Go to **Upload Document** page
3. Upload a PDF, DOCX, or TXT file
4. Click **Generate Summary**, **Generate Flashcards**, or **Generate Practice Test**
5. It should work without CORS errors! ✅

## What's Different?

### Before (Direct API Call):
```
Flutter Web App → ❌ CORS ERROR → OpenAI API
```

### After (Via Edge Functions):
```
Flutter Web App → ✅ Supabase Edge Function → OpenAI API
```

## Troubleshooting

### Error: "OpenAI API key not configured"
- Make sure you added `OPENAI_KEY` as a secret in Supabase Dashboard
- Redeploy the functions after adding the secret

### Error: "Failed to invoke function"
- Check if functions are deployed: `npx supabase functions list`
- Check function logs: `npx supabase functions logs generate-summary`

### Still getting CORS errors?
- Clear your browser cache
- Make sure you're using the updated `openai_service.dart`
- Verify the functions are enabled in `supabase/config.toml`

## Cost Considerations

- **Supabase Edge Functions**: Free tier includes 500K invocations/month
- **OpenAI API**: Charged per token used (GPT-3.5-turbo is cost-effective)

## Security

✅ Your OpenAI API key is now secure on the server (not exposed in client code)
✅ CORS headers are properly configured
✅ Functions can be protected with JWT authentication if needed (currently open for testing)

