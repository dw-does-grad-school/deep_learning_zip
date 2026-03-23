#!/bin/bash

# Project 3 Submission Collection Script
# Collects all 4 notebooks and converts them to PDFs

set -e

# Notebook files
NOTEBOOKS=("cnn_fundamentals.ipynb" "transfer_learning.ipynb" "object_detection.ipynb" "image_segmentation.ipynb")
CODE_ZIP="project3_code_submission.zip"
PDF_OUTPUTS=("project3_part1_cnn_fundamentals.pdf" "project3_part2_transfer_learning.pdf" "project3_part3_object_detection.pdf" "project3_part4_image_segmentation.pdf")
HTML_FALLBACKS=("project3_part1_cnn_fundamentals.html" "project3_part2_transfer_learning.html" "project3_part3_object_detection.html" "project3_part4_image_segmentation.html")
TEMP_DIR="submission_temp"

LINE="=========================================="

echo "$LINE"
echo "Project 3: CNNs in PyTorch - Submission Collection"
echo "$LINE"

echo "Checking required files..."
for notebook in "${NOTEBOOKS[@]}"; do
    if [ ! -f "$notebook" ]; then
        echo "ERROR: $notebook not found. Please ensure all notebooks exist."
        exit 1
    fi
done

echo "\nCreating temporary directory..."
rm -rf "$TEMP_DIR"
mkdir -p "$TEMP_DIR"

echo "Copying notebooks..."
for notebook in "${NOTEBOOKS[@]}"; do
    cp "$notebook" "$TEMP_DIR/"
done

pushd "$TEMP_DIR" >/dev/null
zip -r "../$CODE_ZIP" "${NOTEBOOKS[@]}"
popd >/dev/null
rm -rf "$TEMP_DIR"

echo "✓ Created $CODE_ZIP"

echo "\nConverting notebooks to PDF..."
for i in "${!NOTEBOOKS[@]}"; do
    notebook="${NOTEBOOKS[$i]}"
    pdf_output="${PDF_OUTPUTS[$i]}"
    html_fallback="${HTML_FALLBACKS[$i]}"

    echo "\n  Processing $notebook..."
    rm -f "$pdf_output" "$html_fallback"

    # Try direct PDF conversion
    if ! jupyter nbconvert --to pdf --output="${pdf_output%.pdf}" "$notebook" >/dev/null 2>&1; then
        echo "  Primary PDF conversion failed. Trying LaTeX route..."
        if jupyter nbconvert --to latex "$notebook" >/dev/null 2>&1; then
            TEX_FILE="${notebook%.ipynb}.tex"
            if [ -f "$TEX_FILE" ]; then
                xelatex "$TEX_FILE" >/dev/null 2>&1 || true
                mv "${notebook%.ipynb}.pdf" "$pdf_output" 2>/dev/null || true
            fi
            rm -f "${notebook%.ipynb}."{tex,aux,log,out,fdb_latexmk,fls}
        fi
    fi

    # Fallback to HTML if PDF failed
    if [ ! -f "$pdf_output" ]; then
        echo "  LaTeX route failed. Falling back to HTML export."
        if jupyter nbconvert --to html --output="${html_fallback%.html}" "$notebook" >/dev/null 2>&1; then
            echo "  HTML export succeeded for $notebook."
        else
            echo "  ERROR: Unable to generate PDF or HTML for $notebook."
        fi
    fi
done

echo "\n$LINE"
echo "Submission Summary"
echo "$LINE"

if [ -f "$CODE_ZIP" ]; then
    echo "✓ Code archive: $CODE_ZIP (size: $(du -h "$CODE_ZIP" | cut -f1))"
else
    echo "✗ Missing code archive: $CODE_ZIP"
fi

echo "\nPDF/HTML Status:"
pdf_count=0
html_count=0
for i in "${!PDF_OUTPUTS[@]}"; do
    pdf="${PDF_OUTPUTS[$i]}"
    html="${HTML_FALLBACKS[$i]}"

    if [ -f "$pdf" ]; then
        echo "✓ $pdf (size: $(du -h "$pdf" | cut -f1))"
        ((pdf_count++))
    elif [ -f "$html" ]; then
        echo "⚠ PDF missing; HTML fallback: $html"
        ((html_count++))
    else
        echo "✗ Missing: $pdf"
    fi
done

echo "$LINE"
if [ -f "$CODE_ZIP" ] && [ $pdf_count -eq 4 ]; then
    echo "✓ All submissions ready!"
    echo "Upload the following to Gradescope:"
    echo "  1. $CODE_ZIP"
    for pdf in "${PDF_OUTPUTS[@]}"; do
        echo "  2. $pdf"
    done
elif [ $html_count -gt 0 ]; then
    echo "⚠ Some PDFs missing. Convert HTML files to PDF before uploading:"
    for i in "${!HTML_FALLBACKS[@]}"; do
        html="${HTML_FALLBACKS[$i]}"
        if [ -f "$html" ]; then
            echo "  - Open $html in browser and use Print → Save as PDF"
        fi
    done
else
    echo "Submission incomplete. Please resolve the issues above."
fi

echo "$LINE"
echo "\nGenerated files:"
ls -lh "$CODE_ZIP" "${PDF_OUTPUTS[@]}" "${HTML_FALLBACKS[@]}" 2>/dev/null || echo "Some files missing."
