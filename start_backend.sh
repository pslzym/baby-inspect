#!/bin/bash

export PYENV_ROOT=/root/.pyenv
export PATH="$PYENV_ROOT/bin:$PATH"
eval "$(pyenv init -)"

cd "$(dirname "$0")/backend"
pyenv exec python -m uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload