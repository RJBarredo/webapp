import { serve } from "https://deno.land/std@0.168.0/http/server.ts";

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
};

serve(async (req: Request) => {
  // Handle CORS preflight requests
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }

  try {
    const { documentText, count = 5 } = await req.json();

    if (!documentText) {
      return new Response(
        JSON.stringify({ error: "Document text is required" }), 
        { status: 400, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      );
    }

    const OPENAI_KEY = Deno.env.get("OPENAI_KEY");
    
    if (!OPENAI_KEY) {
      return new Response(
        JSON.stringify({ error: "OpenAI API key not configured" }), 
        { status: 500, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      );
    }

    const prompt = `Based on the following document, create exactly ${count} multiple-choice practice test questions.

Document content:
${documentText}

Requirements:
- Create ${count} questions that test understanding of the material
- Each question should have 4 options (A, B, C, D)
- Mark the correct answer
- Format your response as JSON array only, no other text
- Use this exact format: [{"question": "...", "options": ["A. ...", "B. ...", "C. ...", "D. ..."], "correct": "A"}]

Generate the practice test:`;

    const response = await fetch("https://api.openai.com/v1/chat/completions", {
      method: "POST",
      headers: {
        "Authorization": `Bearer ${OPENAI_KEY}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        model: "gpt-3.5-turbo",
        messages: [
          {
            role: "user",
            content: prompt,
          },
        ],
        temperature: 0.7,
        max_tokens: 2500,
      }),
    });

    if (!response.ok) {
      const error = await response.text();
      throw new Error(`OpenAI API error: ${error}`);
    }

    const data = await response.json();
    let content = data.choices[0].message.content;

    // Clean up the response
    content = content.replace(/```json/g, '').replace(/```/g, '').trim();

    const questions = JSON.parse(content);

    return new Response(
      JSON.stringify({ questions }), 
      { 
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
        status: 200,
      }
    );

  } catch (err) {
    console.error('Error:', err);
    return new Response(
      JSON.stringify({ error: err.message }), 
      { 
        status: 500,
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      }
    );
  }
});

