"""Optional replay of historical noun extraction and screening. Requires original MeCab dictionary.
Does not overwrite adopted tokens; writes candidate tokens for comparison.
"""
from pathlib import Path
import argparse
import pandas as pd
import re
import MeCab

# 名詞のみ取り出す関数を書く
# numpy docstring: https://qiita.com/flcn-x/items/393c6f1f1e1e5abec906
def pick_nouns(part_response:str, picked_pos:list = ["名詞"]) -> list:
    """
    参加者の比喩産出課題に対する反応を入力し、入力に含まれる名詞を含む特徴を回答

    Parameters
    ----------
    part_response: str
        参加者の比喩産出課題に対する回答
    picked_pos: list
        どの品詞を抽出するか (defaultは名詞)

    Returns
    -------
    feature_lst: list
        特徴（名詞）を抽出

    Raises
    ------
    TypeError
        入力がnp.nan (df_mpdmにはたくさんある)のとき返り値は0
    IndexError
        入力が空文字のとき返り値は0

    """
    #初期化
    feature_lst = []#特徴語の列挙

    #参加者の反応を形態素解析
    try:
        parsed_text = m.parse(part_response)
    except TypeError:
        #入力がnp.nan
        return 0
    
    #EOSと不要改行の削除
    parsed_text = parsed_text.replace("EOS", "").rstrip()

    # 形態素解析結果をひとつずつバラしていく
    try:
        for morphs in parsed_text.split("\n"):
            morphs = morphs.split("\t")[1]
            morph_lst = morphs.split(",")

            morph_pos = morph_lst[0]#品詞
            morph = morph_lst[6]#原型
            
            #名詞が含まれていたらリストに追加する
            if morph_pos in picked_pos:
                feature_lst.append(morph)
    except IndexError:
        #入力が空文字
        return 0        

    return feature_lst


# ============================================================
# 5. MeCab解析関数
# ============================================================

def parse_mecab_nodes(text):
    """
    MeCabでtextを解析し、形態素ごとの情報をlist[dict]で返す。

    IPA/NEologd形式では feature は概ね以下：
    品詞,品詞細分類1,品詞細分類2,品詞細分類3,活用型,活用形,原形,読み,発音
    """
    if text is None:
        return []

    text = str(text).strip()

    if text == "":
        return []

    node = tagger.parseToNode(text)
    nodes = []

    while node:
        surface = node.surface

        # BOS/EOSはsurfaceが空なので除く
        if surface != "":
            features = node.feature.split(",")

            # feature長が足りない場合に備える
            pos = features[0] if len(features) > 0 else ""
            pos1 = features[1] if len(features) > 1 else ""
            pos2 = features[2] if len(features) > 2 else ""
            pos3 = features[3] if len(features) > 3 else ""
            conj_type = features[4] if len(features) > 4 else ""
            conj_form = features[5] if len(features) > 5 else ""
            lemma = features[6] if len(features) > 6 else surface
            reading = features[7] if len(features) > 7 else ""
            pronunciation = features[8] if len(features) > 8 else ""

            nodes.append({
                "mecab_surface": surface,
                "mecab_pos": pos,
                "mecab_pos1": pos1,
                "mecab_pos2": pos2,
                "mecab_pos3": pos3,
                "mecab_conj_type": conj_type,
                "mecab_conj_form": conj_form,
                "mecab_lemma": lemma,
                "mecab_reading": reading,
                "mecab_pronunciation": pronunciation,
                "mecab_feature": node.feature
            })

        node = node.next

    return nodes


def is_adjectival_noun_stem(text):
    """
    厳格運用：
    noun_sepをMeCabで解析し、1つでも
    名詞,形容動詞語幹
    と判定された形態素があれば除外対象とする。
    """
    nodes = parse_mecab_nodes(text)

    for nd in nodes:
        if nd["mecab_pos"] == "名詞" and nd["mecab_pos1"] == "形容動詞語幹":
            return True

    return False



# ============================================================
# 3. 基本的な表記修正
# ============================================================

def basic_recode_noun_sep(text):
    """
    項目としては維持するが、表記だけ機械的に修正する。

    現在の修正：
    - 前後空白の削除
    - 末尾の「。」を削除
    - 中黒「・」を削除

    例：
    - 涙。 -> 涙
    - ミルフィー・ユ -> ミルフィーユ
    """
    if pd.isna(text):
        return text, ""

    original = str(text).strip()
    recoded = original
    reasons = []

    if recoded.endswith("。"):
        recoded = re.sub(r"。+$", "", recoded)
        reasons.append("removed trailing Japanese period")

    if "・" in recoded:
        recoded = recoded.replace("・", "")
        reasons.append("removed middle dot")

    recoded = recoded.strip()

    return recoded, "; ".join(reasons)
# ============================================================
# 5. 自動除外ルール
# ============================================================

GENERIC_INVALID_NOUN_SEP = {
    "よう",
    "さ",
    "もの",
    "こと"
}

ADDITIONAL_INVALID_NOUN_SEP = {
    "っ子",
    "ガエル"
}


def contains_latin(text):
    if pd.isna(text):
        return False
    return bool(re.search(r"[A-Za-z]", str(text)))


def contains_digit(text):
    if pd.isna(text):
        return False
    return bool(re.search(r"[0-9０-９]", str(text)))


def is_symbol_only(text):
    if pd.isna(text):
        return False

    s = str(text).strip()

    if s == "":
        return True

    has_japanese = bool(re.search(r"[ぁ-んァ-ヶ一-龥々〆ヵヶ]", s))
    has_latin_or_digit = bool(re.search(r"[A-Za-z0-9０-９]", s))

    return not (has_japanese or has_latin_or_digit)


def is_one_char_hiragana(text):
    if pd.isna(text):
        return False

    s = str(text).strip()

    return bool(re.fullmatch(r"[ぁ-ん]", s))


def is_generic_invalid_noun_sep(text):
    if pd.isna(text):
        return False

    s = str(text).strip()

    return s in GENERIC_INVALID_NOUN_SEP


def is_additional_invalid_noun_sep(text):
    if pd.isna(text):
        return False

    s = str(text).strip()

    return s in ADDITIONAL_INVALID_NOUN_SEP


def get_auto_exclusion_reason(text):
    reasons = []

    if contains_latin(text):
        reasons.append("auto_exclude: contains Latin letters")

    if contains_digit(text):
        reasons.append("auto_exclude: contains digits")

    if is_symbol_only(text):
        reasons.append("auto_exclude: symbol only")

    if is_one_char_hiragana(text):
        reasons.append("auto_exclude: one-character hiragana")

    if is_generic_invalid_noun_sep(text):
        reasons.append("auto_exclude: generic/semantically unclear noun_sep")

    if is_additional_invalid_noun_sep(text):
        reasons.append("auto_exclude: additionally marked invalid noun_sep")

    return "; ".join(reasons)



def main():
    global m, tagger
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--mecab-args', required=True, help='MeCab options for IPA/NEologd, e.g. -r ... -d ...')
    parser.add_argument('--root', type=Path, default=Path(__file__).resolve().parent.parent)
    args = parser.parse_args()
    m = tagger = MeCab.Tagger(args.mecab_args)
    root = args.root
    rules = root/'Materials/StudyA/normalization'
    u = pd.read_csv(rules/'manual_normalization.csv', keep_default_na=False)
    e = pd.read_csv(rules/'manual_exclusions.csv', keep_default_na=False)
    mapping = {(r.description_id,r.source_form):r.target_form for r in u.itertuples()}
    excluded = set(zip(e.description_id,e.source_form))
    data = pd.read_csv(root/'Datasets/StudyA_production_responses.csv', keep_default_na=False)
    output = []
    for row in data[data.valid_slot.eq(1)].itertuples():
        nouns = pick_nouns(row.response_retained_historical)
        if nouns == 0: continue
        i = 0
        for noun in nouns:
            if is_adjectival_noun_stem(noun): continue
            clean,_ = basic_recode_noun_sep(noun)
            key = (row.description_id,clean)
            if key in excluded: continue
            final = mapping.get(key,clean)
            if not final or get_auto_exclusion_reason(final): continue
            i += 1
            output.append((row.participant_id,row.description_id,row.trial_number,row.slot,i,noun,final))
    cols = ['participant_id','description_id','trial_number','slot','token_index','extracted_noun','normalized_vehicle']
    result = pd.DataFrame(output,columns=cols)
    out = root/'Analyses/results'; out.mkdir(parents=True,exist_ok=True)
    result.to_csv(out/'candidate_noun_tokens.csv',index=False)
    print('Candidate tokens:',len(result),'; adopted tokens: 44645. Do not replace adopted data.')
if __name__ == '__main__': main()
