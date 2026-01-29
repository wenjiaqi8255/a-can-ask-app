//
// api.ts
// Edge Function - Symptom Analysis API
//
// Created by Claude on 2026/01/29.
//

import { Hono } from 'hono';
import { z } from 'zod';

// MARK: - Request Schema Validation

const AnalyzeSymptomSchema = z.object({
  bodyPart: z.string().min(1),
  painLevel: z.number().int().min(1).max(10),
  history: z.array(z.object({
    bodyPart: z.string(),
    painLevel: z.number(),
    timestamp: z.string()
  })).optional()
});

type AnalyzeSymptomRequest = z.infer<typeof AnalyzeSymptomSchema>;

// MARK: - Response Schema

const AnalyzeSymptomResponseSchema = z.object({
  analysis: z.string(),
  confidence: z.number().min(0).max(1),
  timestamp: z.string()
});

type AnalyzeSymptomResponse = z.infer<typeof AnalyzeSymptomResponseSchema>;

// MARK: - Constants

const SILICONFLOW_API_URL = 'https://api.siliconflow.com/v1/chat/completions';
const MODEL_NAME = 'THUDM/glm-4-32b-chat';

// MARK: - Environment Variables (set in Cloudflare Workers dashboard)

const API_KEY = process.env.SILICONFLOW_API_KEY || '';
const RATE_LIMIT_REQUESTS = 60; // requests per minute
const RATE_LIMIT_WINDOW = 60000; // 60 seconds

// MARK: - Rate Limiter (simple in-memory)

class RateLimiter {
  private requests: number[] = [];

  canMakeRequest(): boolean {
    const now = Date.now();
    // Remove old requests outside the time window
    this.requests = this.requests.filter(time => now - time < RATE_LIMIT_WINDOW);

    if (this.requests.length < RATE_LIMIT_REQUESTS) {
      this.requests.push(now);
      return true;
    }

    return false;
  }
}

const rateLimiter = new RateLimiter();

// MARK: - API Handler

const app = new Hono();

app.post('/api/analyze-symptom', async (c) => {
  // 1. Parse request
  const rawBody = await c.req.json();
  const validationResult = AnalyzeSymptomSchema.safeParse(rawBody);

  if (!validationResult.success) {
    return c.json({
      error: `Invalid request: ${validationResult.error.errors.map(e => e.message).join(', ')}`
    }, 400);
  }

  const request: AnalyzeSymptomRequest = validationResult.data;

  // 2. Rate limiting
  if (!rateLimiter.canMakeRequest()) {
    return c.json({
      error: 'Rate limit exceeded. Please try again later.'
    }, 429);
  }

  // 3. Validate body part name
  const validBodyParts = [
    'head', 'face', 'neck', 'scalp', 'jaw',
    'chest', 'abdomen', 'back', 'spine', 'shoulders', 'hips',
    'left_arm', 'right_arm', 'left_elbow', 'right_elbow',
    'left_forearm', 'right_forearm', 'left_wrist', 'right_wrist',
    'left_hand', 'right_hand', 'left_thigh', 'right_thigh',
    'left_knee', 'right_knee', 'left_calf', 'right_calf',
    'left_ankle', 'right_ankle', 'left_foot', 'right_foot'
  ];

  if (!validBodyParts.includes(request.bodyPart)) {
    return c.json({
      error: `Invalid body part: ${request.bodyPart}`
    }, 400);
  }

  // 4. Call SiliconFlow API
  try {
    const analysis = await callSiliconFlowAPI(request);

    return c.json(analysis, 200);
  } catch (error) {
    console.error('SiliconFlow API error:', error);

    // Determine appropriate error status
    if (error instanceof Error) {
      if (error.message.includes('timeout') || error.message.includes('ETIMEDOUT')) {
        return c.json({
          error: 'Request timeout. Please try again.'
        }, 504);
      }

      if (error.message.includes('fetch') || error.message.includes('ECONNREFUSED')) {
        return c.json({
          error: 'Service unavailable. Please try again later.'
        }, 502);
      }
    }

    return c.json({
      error: 'Internal server error. Please try again.'
    }, 500);
  }
});

// MARK: - Health Check

app.get('/health', (c) => {
  return c.json({
    status: 'healthy',
    timestamp: new Date().toISOString(),
    version: '1.0.0'
  });
});

// MARK: - SiliconFlow API Integration

async function callSiliconFlowAPI(request: AnalyzeSymptomRequest): Promise<AnalyzeSymptomResponse> {
  const prompt = buildPrompt(request);

  const response = await fetch(SILICONFLOW_API_URL, {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      'Authorization': `Bearer ${API_KEY}`
    },
    body: JSON.stringify({
      model: MODEL_NAME,
      messages: [
        {
          role: 'user',
          content: prompt
        }
      ],
      temperature: 0.7,
      max_tokens: 500
    }),
    signal: AbortSignal.timeout(6000) // 6 second timeout
  });

  if (!response.ok) {
    throw new Error(`SiliconFlow API error: ${response.status} ${response.statusText}`);
  }

  const data = await response.json();

  // Extract analysis from LLM response
  const content = data.choices[0]?.message?.content || 'Analysis unavailable';

  // Parse confidence score (simplified - in production, use more sophisticated parsing)
  const confidence = parseConfidence(content);

  return {
    analysis: content,
    confidence,
    timestamp: new Date().toISOString()
  };
}

// MARK: - Prompt Building

function buildPrompt(request: AnalyzeSymptomRequest): string {
  let prompt = `Analyze the following symptom and provide health insights:\n\n`;
  prompt += `Body Part: ${request.bodyPart}\n`;
  prompt += `Pain Level: ${request.painLevel}/10 (${getPainDescription(request.painLevel)})\n`;

  if (request.history && request.history.length > 0) {
    prompt += `\nRecent History:\n`;
    request.history.slice(0, 5).forEach((entry, index) => {
      prompt += `${index + 1}. ${entry.bodyPart} - Pain level ${entry.painLevel}/10 (${entry.timestamp})\n`;
    });
  }

  prompt += `\nPlease provide:\n`;
  prompt += `1. A brief analysis of the symptom\n`;
  prompt += `2. Possible causes or contributing factors\n`;
  prompt += `3. Self-care recommendations\n`;
  prompt += `4. When to seek medical attention\n\n`;
  prompt += `Format your response as a concise paragraph (2-3 sentences).`;

  return prompt;
}

function getPainDescription(level: number): string {
  if (level <= 3) return 'mild';
  if (level <= 6) return 'moderate';
  if (level <= 8) return 'severe';
  return 'very severe';
}

function parseConfidence(content: string): number {
  // Simplified confidence extraction
  // In production, use more sophisticated NLP
  const hasCaution = content.toLowerCase().includes('consult') ||
                     content.toLowerCase().includes('medical advice');
  const hasDisclaimer = content.toLowerCase().includes('may') ||
                      content.toLowerCase().includes('might');

  if (hasCaution || hasDisclaimer) {
    return 0.7; // Lower confidence when disclaimers present
  }

  return 0.85; // Default confidence
}

// MARK: - Export

export default app;
export type { AnalyzeSymptomRequest, AnalyzeSymptomResponse };
