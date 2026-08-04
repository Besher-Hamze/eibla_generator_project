"""
مولد مشاريع التخرج - قراءة من Excel
الأعمدة المتوقعة: العنوان، الوصف، التقنيات
يستخدم Ollama + Chroma + Embeddings متعددة اللغات.
"""

import os
import requests
import pandas as pd
from langchain_community.vectorstores import Chroma
from langchain_community.embeddings import HuggingFaceEmbeddings
from langchain_core.documents import Document

# ==================== الإعدادات ====================
OLLAMA_URL = "http://localhost:11434/api/chat"
DEFAULT_MODEL = "qwen2.5:3b"
EXCEL_FILE = "projects.xlsx"
PERSIST_DIR = "./chroma_db_excel"
TOP_K = 5
MAX_HISTORY_TURNS = 3

# أسماء الأعمدة في ملف Excel
COL_TITLE = "العنوان"
COL_DESC = "الوصف"
COL_TECH = "التقنيات"


# ==================== دوال الاتصال مع Ollama ====================
def call_ollama(prompt: str, model: str = DEFAULT_MODEL) -> str:
    """استدعاء نموذج Ollama للحصول على الرد."""
    try:
        response = requests.post(
            OLLAMA_URL,
            json={
                "model": model,
                "messages": [{"role": "user", "content": prompt}],
                "stream": False,
            },
            timeout=300,
        )
        return response.json()["message"]["content"]
    except Exception as e:
        return (
            f"❌ خطأ في الاتصال مع Ollama: {str(e)}\n"
            "تأكد من تشغيل Ollama بالأمر: ollama serve"
        )


# ==================== تحميل المشاريع من Excel ====================
def load_projects_from_excel(excel_path: str):
    """
    قراءة ملف Excel وتحويله إلى قائمة من الوثائق للبحث المتجه.
    الأعمدة: العنوان، الوصف، التقنيات.
    """
    df = pd.read_excel(excel_path, engine="openpyxl")

    df = df.dropna(how="all")
    df = df.dropna(subset=[COL_TITLE], how="all")

    documents = []
    for _, row in df.iterrows():
        title = str(row.get(COL_TITLE, "")).strip()
        description = str(row.get(COL_DESC, "")).strip()
        technologies = str(row.get(COL_TECH, "")).strip()

        if not title or title.lower() == "nan":
            continue

        if description.lower() == "nan":
            description = ""
        if technologies.lower() == "nan":
            technologies = ""

        content = (
            f"العنوان: {title}\n"
            f"الوصف: {description}\n"
            f"التقنيات: {technologies}"
        )
        documents.append(
            Document(
                page_content=content,
                metadata={
                    "title": title,
                    "technologies": technologies,
                },
            )
        )

    return documents


# ==================== تهيئة قاعدة البيانات المتجهة ====================
def initialize_vectordb():
    """بناء أو تحميل قاعدة بيانات Chroma من المشاريع."""
    if not os.path.exists(EXCEL_FILE):
        print(f"❌ ملف {EXCEL_FILE} غير موجود في المجلد الحالي!")
        return None

    embeddings = HuggingFaceEmbeddings(
        model_name="sentence-transformers/paraphrase-multilingual-MiniLM-L12-v2"
    )

    if os.path.exists(PERSIST_DIR) and os.listdir(PERSIST_DIR):
        print("⏳ جاري تحميل قاعدة البيانات المتجهة الموجودة...")
        db = Chroma(persist_directory=PERSIST_DIR, embedding_function=embeddings)
    else:
        print("⏳ جاري قراءة المشاريع من ملف Excel...")
        documents = load_projects_from_excel(EXCEL_FILE)
        print(f"✅ تم تحميل {len(documents)} مشروع.")

        if not documents:
            print("❌ لم يتم العثور على أي مشروع صالح في الملف!")
            return None

        print("⏳ جاري إنشاء قاعدة البيانات المتجهة (قد يستغرق دقيقة)...")
        db = Chroma.from_documents(
            documents=documents,
            embedding=embeddings,
            persist_directory=PERSIST_DIR,
        )

    return db


# ==================== البحث وتوليد الرد ====================
def search_similar(query: str, db, k: int = TOP_K) -> str:
    """البحث عن أقرب k مشروع للسؤال."""
    if db is None:
        return ""
    results = db.similarity_search(query, k=k)
    return "\n\n---\n\n".join(doc.page_content for doc in results)


def search_projects(query: str, db, k: int = 3) -> list:
    """إرجاع أقرب المشاريع مع تفاصيلها."""
    if db is None:
        return []

    try:
        rows = db.similarity_search_with_score(query, k=k)
        docs_with_scores = rows
    except Exception:
        docs = db.similarity_search(query, k=k)
        docs_with_scores = [(doc, None) for doc in docs]

    projects = []
    for idx, (doc, score) in enumerate(docs_with_scores, start=1):
        metadata = doc.metadata or {}
        projects.append(
            {
                "rank": idx,
                "title": metadata.get("title", ""),
                "description": _extract_field_from_content(doc.page_content, "الوصف:"),
                "technologies": _extract_field_from_content(
                    doc.page_content, "التقنيات:"
                ),
                "full_text": doc.page_content,
                "score": score,
            }
        )

    return projects


def _extract_field_from_content(content: str, key: str) -> str:
    """استخراج قيمة سطر يبدأ بمفتاح معين من نص الـ document."""
    for line in content.splitlines():
        if line.startswith(key):
            return line.replace(key, "", 1).strip()
    return ""


def format_history(history: list, max_turns: int = MAX_HISTORY_TURNS) -> str:
    """تحويل آخر عدة أدوار من المحادثة إلى نص."""
    if not history:
        return ""
    recent = history[-max_turns * 2 :]
    lines = ["المحادثة السابقة:"]
    for msg in recent:
        role_ar = "الطالب" if msg["role"] == "user" else "المساعد"
        lines.append(f"{role_ar}: {msg['content']}")
    return "\n".join(lines)


def generate_response(
    user_input: str,
    context: str,
    conversation_history: str = "",
    model: str = DEFAULT_MODEL,
) -> str:
    """توليد رد المساعد بناءً على السؤال والمشاريع المشابهة."""
    has_history = bool(conversation_history.strip())

    if has_history:
        mode_instructions = """- الطالب يتابع المحادثة ويريد المزيد عن فكرة اختارها أو ذكرها.
- قدّم **تفاصيل موسعة** لتلك الفكرة فقط (لا تعرض أفكاراً جديدة إلا إذا طلب ذلك صراحة):
  1. عنوان المشروع
  2. وصف تفصيلي
  3. التقنيات والأدوات المقترحة
  4. المكتبات المطلوبة
  5. خطوات التنفيذ الأساسية
  6. الفوائد المتوقعة
  7. التحديات المحتملة وحلولها"""
    else:
        mode_instructions = """- الطالب يطلب أفكار مشاريع جديدة.
- قدّم **2 أو 3 أفكار فقط** (لا أكثر)، بشكل **مختصر ومرقّم**:
  **الفكرة 1:** عنوان + وصف قصير (2-3 جمل) + 3-4 تقنيات أساسية
  **الفكرة 2:** ...
  **الفكرة 3:** ... (اختياري)
- في نهاية الرد اكتب: «اختر رقم الفكرة أو اكتب المزيد عن الفكرة التي تهمك لأعطيك تفاصيلها.»
- **لا** تفصّل كثيراً في هذه المرحلة — احتفظ بالتفاصيل للمتابعة."""

    prompt = f"""أنت مساعد ذكي متخصص في توليد أفكار مشاريع تخرج في هندسة المعلوماتية والذكاء الاصطناعي.

المشاريع المشابهة من قاعدة البيانات (كل سجل يتضمن: العنوان، الوصف، التقنيات — للاستئناس فقط):
{context}

{conversation_history}

سؤال/طلب الطالب الحالي: {user_input}

المطلوب منك:
{mode_instructions}

- لا تنسخ المشاريع الموجودة حرفياً، بل استلهم منها.
- تأكد أن التقنيات حديثة وعملية والشرح منظم وواضح بالعربية.

الرد:"""
    return call_ollama(prompt, model=model)


# ==================== حلقة المحادثة الرئيسية ====================
def main():
    print("=" * 60)
    print("🎓 مولد مشاريع التخرج - Excel")
    print("=" * 60)

    vectordb = initialize_vectordb()
    if vectordb is None:
        print("❌ فشل تحميل قاعدة البيانات. الخروج...")
        return

    print("\n✅ النظام جاهز!")
    print("💡 اكتب سؤالك، أو 'خروج' / 'exit' للإنهاء.")
    print("-" * 60)

    conversation = []

    while True:
        try:
            user_input = input("\n👤 أنت: ").strip()
        except (EOFError, KeyboardInterrupt):
            print("\n👋 مع السلامة!")
            break

        if not user_input:
            continue
        if user_input.lower() in ["خروج", "exit", "quit", "q"]:
            print("👋 مع السلامة!")
            break

        context = search_similar(user_input, vectordb, k=TOP_K)
        history_text = format_history(conversation)

        print("\n⏳ جاري التوليد...\n")
        response = generate_response(user_input, context, history_text)

        print(f"🤖 المساعد:\n{response}")
        print("-" * 60)

        conversation.append({"role": "user", "content": user_input})
        conversation.append({"role": "assistant", "content": response})


if __name__ == "__main__":
    main()
