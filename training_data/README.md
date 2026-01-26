# WriteThatDown - Fine-tuning Dataset

This dataset is designed to fine-tune a small LLM (e.g., Qwen3-0.6B) to extract and categorize items from voice transcriptions.

## Dataset Format

JSONL format with fields:
- `instruction`: The system prompt
- `input`: The transcription text
- `output`: Expected JSON output

Example:
```json
{"instruction": "Extract items...", "input": "Buy milk and call mom", "output": "{\"items\":[{\"text\":\"Buy milk\",\"category\":\"task\"},{\"text\":\"Call mom\",\"category\":\"task\"}]}"}
```

## Categories

- **task**: Actions to do (buy, call, schedule, fix, etc.)
- **idea**: Possibilities, brainstorming (what if, maybe, we could)
- **note**: Information, facts (passwords, times, dates)
- **question**: Asking for information (how, why, what, where)

## Dataset Statistics

- **359 training examples**
- **464 total items**
- 7 empty/edge case examples
- 95 multi-item examples (26%)

Category distribution:
| Category | Count | % |
|----------|-------|------|
| task | 222 | 47.8% |
| note | 82 | 17.7% |
| idea | 81 | 17.5% |
| question | 79 | 17.0% |

### What's Included
- Single items of all categories
- Multi-item with "and", "also", commas, "then", periods, numbered lists
- Edge cases: empty input, filler words only, gibberish
- Natural speech patterns with "um", "like", "so"
- Consistent splitting: only splits on separate *actions*, not lists of nouns

## Fine-tuning with Unsloth + QAT

Use this [Colab notebook](https://colab.research.google.com/github/unslothai/notebooks/blob/main/nb/Qwen3_(0_6B)-Phone_Deployment.ipynb) as a base, then modify:

### 1. Install Dependencies

```python
!pip install --upgrade unsloth unsloth_zoo
!pip install torchao==0.14.0 executorch pytorch_tokenizers
```

### 2. Load Model with QAT

```python
from unsloth import FastLanguageModel

model, tokenizer = FastLanguageModel.from_pretrained(
    model_name = "unsloth/Qwen3-0.6B",
    max_seq_length = 1024,
    full_finetuning = True,
    qat_scheme = "phone-deployment",  # QAT for better accuracy
)
```

### 3. Prepare Dataset

```python
from datasets import load_dataset

# Upload item_parser_dataset.jsonl to your Colab or HuggingFace
dataset = load_dataset("json", data_files="item_parser_dataset.jsonl")

def format_prompt(example):
    return {
        "text": f"""<|im_start|>system
{example['instruction']}<|im_end|>
<|im_start|>user
{example['input']}<|im_end|>
<|im_start|>assistant
{example['output']}<|im_end|>"""
    }

dataset = dataset.map(format_prompt)
```

### 4. Fine-tune

```python
from trl import SFTTrainer
from transformers import TrainingArguments

trainer = SFTTrainer(
    model = model,
    tokenizer = tokenizer,
    train_dataset = dataset["train"],
    dataset_text_field = "text",
    max_seq_length = 1024,
    args = TrainingArguments(
        per_device_train_batch_size = 2,
        gradient_accumulation_steps = 4,
        warmup_steps = 10,
        max_steps = 100,  # Increase for better results
        learning_rate = 2e-4,
        fp16 = True,
        logging_steps = 10,
        output_dir = "outputs",
    ),
)

trainer.train()
```

### 5. Save & Export

```python
# Save the model
model.save_pretrained("item-parser-model")
tokenizer.save_pretrained("item-parser-model")

# Push to HuggingFace Hub (optional)
model.push_to_hub("your-username/item-parser-qwen3")
```

## Deploying to iOS with Cactus

After fine-tuning, convert for Cactus:

```bash
# Clone Cactus
git clone https://github.com/cactus-compute/cactus && cd cactus && source ./setup

# Convert with LoRA (if using PEFT)
cactus convert Qwen/Qwen3-0.6B ./item-parser-weights --lora ./item-parser-model

# Or for full fine-tune, just convert the merged model
cactus convert ./item-parser-model ./item-parser-weights

# Build for iOS
cactus build --apple
```

Then integrate the `cactus-ios.xcframework` and model weights into your Xcode project.

## Expected Performance

After fine-tuning with QAT:
- Model size: ~300-500MB
- Inference speed: ~40-60 tokens/sec on iPhone 15+
- Accuracy: Should be significantly higher than generic pre-trained models

## Tips for Better Results

1. **More data**: Add 100-200 more examples for edge cases
2. **Data augmentation**: Vary the phrasing of inputs
3. **Longer training**: Run for 200-500 steps
4. **Validation set**: Hold out 10% for testing
5. **Test thoroughly**: Test on real voice transcriptions which may have errors
