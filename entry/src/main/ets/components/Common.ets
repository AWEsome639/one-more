/**
 * 通用组件 —— 等级头卡 / 游戏卡 / 连胜火焰 / 筛选条 / 统计胶囊
 *
 * 全部从 Design.ets 取数值，**组件里不出现魔法数字**。
 * 动效一律走 Motion 的时长，按下必有 0.96 缩放反馈。
 */

import { LengthMetrics } from '@kit.ArkUI';
import { GameIcons } from '../core/GameIcons';
import { TG } from '../core/GameI18n';
import { Bp } from '../core/Bp';
import { LevelCurve } from '../core/LevelCurve';
import { Tv } from '../core/Tv';
import { Haptics } from '../core/Haptics';
import { Digits, I18n } from '../core/I18n';   // ★ 2026-10-16 数字本地化
import { FontSize, Space, Radius, Palette, Motion, Theme, Shadow, Overlay, Accent, Cell } from '../core/Design';
import { GameMeta, GameCategory, CatCount, colorOf, enterDelay, catLabelEn, ACCENT_TAG, ACCENT_DEEP_TAG, displayName, displayTagline } from '../core/GameRegistry';
import { L, TN } from '../core/I18n';
import { ProgressStore } from '../core/ProgressStore';   // ★ 2026-11-08：卡片自己取连胜/今日（净解析走 CardBadgeCache）

// ─── ICON_MAP:BEGIN（由 tools/gen_icon_map.py 生成，勿手改）───
/**
 * 游戏图标资源表（全部游戏，每款一张预渲染位图）。
 *
 * 图标由 `tools/gen_game_icons.py` 生成到 `resources/base/media/gico_<id>.png`：
 *   · 改前 354 款共用 69 个 emoji（327 款跟别人撞脸）
 *   · 改后每款一张 192px 位图，感知哈希 354/354 互不相同
 * 这里是**字面量**表（不是 `$r('app.media.' + id)`）：
 * `$r()` 走编译期解析，拼出来的字符串没法保证在真机上能解析。
 */
const ICON_MAP: Record<string, Resource> = {
  'bejeweled': $r('app.media.gico_bejeweled'),
  'breakout': $r('app.media.gico_breakout'),
  'bubble_shooter': $r('app.media.gico_bubble_shooter'),
  'checkers': $r('app.media.gico_checkers'),
  'compound_connect': $r('app.media.gico_compound_connect'),
  'connect_four': $r('app.media.gico_connect_four'),
  'continuous_paired_associate': $r('app.media.gico_continuous_paired_associate'),
  'doodle_jump': $r('app.media.gico_doodle_jump'),
  'double_trouble': $r('app.media.gico_double_trouble'),
  'dual_mirror': $r('app.media.gico_dual_mirror'),
  'flappy': $r('app.media.gico_flappy'),
  'freecell': $r('app.media.gico_freecell'),
  'g2048': $r('app.media.gico_g2048'),
  'game24': $r('app.media.gico_game24'),
  'go9': $r('app.media.gico_go9'),
  'gomoku': $r('app.media.gico_gomoku'),
  'hanoi': $r('app.media.gico_hanoi'),
  'kakuro_mini': $r('app.media.gico_kakuro_mini'),
  'life_game': $r('app.media.gico_life_game'),
  'lock_pattern': $r('app.media.gico_lock_pattern'),
  'mahjong_solitaire': $r('app.media.gico_mahjong_solitaire'),
  'mancala': $r('app.media.gico_mancala'),
  'mandelbrot': $r('app.media.gico_mandelbrot'),
  'mastermind': $r('app.media.gico_mastermind'),
  'match3': $r('app.media.gico_match3'),
  'memory': $r('app.media.gico_memory'),
  'minesweeper': $r('app.media.gico_minesweeper'),
  'nim': $r('app.media.gico_nim'),
  'peg_solitaire': $r('app.media.gico_peg_solitaire'),
  'phonetic_guess': $r('app.media.gico_phonetic_guess'),
  'pong': $r('app.media.gico_pong'),
  'reversi': $r('app.media.gico_reversi'),
  'schulte': $r('app.media.gico_schulte'),
  'sieve_visualizer': $r('app.media.gico_sieve_visualizer'),
  'simon_says': $r('app.media.gico_simon_says'),
  'slide15': $r('app.media.gico_slide15'),
  'snake': $r('app.media.gico_snake'),
  'snake_3d': $r('app.media.gico_snake_3d'),
  'sokoban': $r('app.media.gico_sokoban'),
  'solitaire': $r('app.media.gico_solitaire'),
  'sorting_visualizer': $r('app.media.gico_sorting_visualizer'),
  'spider_solitaire': $r('app.media.gico_spider_solitaire'),
  'sudoku_hex': $r('app.media.gico_sudoku_hex'),
  'tetris': $r('app.media.gico_tetris'),
  'tic_tac_toe': $r('app.media.gico_tic_tac_toe'),
  'wordle': $r('app.media.gico_wordle'),
  'akari': $r('app.media.gico_akari'),
  'alphabet_sudoku': $r('app.media.gico_alphabet_sudoku'),
  'binary_puzzle': $r('app.media.gico_binary_puzzle'),
  'block_escape': $r('app.media.gico_block_escape'),
  'bridges': $r('app.media.gico_bridges'),
  'bridges_all': $r('app.media.gico_bridges_all'),
  'color_flood': $r('app.media.gico_color_flood'),
  'crown': $r('app.media.gico_crown'),
  'dominosa': $r('app.media.gico_dominosa'),
  'fillomino': $r('app.media.gico_fillomino'),
  'futoshiki': $r('app.media.gico_futoshiki'),
  'gokigen_naname': $r('app.media.gico_gokigen_naname'),
  'heyawake': $r('app.media.gico_heyawake'),
  'hitori': $r('app.media.gico_hitori'),
  'hitori_all': $r('app.media.gico_hitori_all'),
  'kakurasu_sums': $r('app.media.gico_kakurasu_sums'),
  'kakuro': $r('app.media.gico_kakuro'),
  'kenken': $r('app.media.gico_kenken'),
  'klotski': $r('app.media.gico_klotski'),
  'kurodoko': $r('app.media.gico_kurodoko'),
  'lighthouses': $r('app.media.gico_lighthouses'),
  'lights_out': $r('app.media.gico_lights_out'),
  'magnets': $r('app.media.gico_magnets'),
  'masyu': $r('app.media.gico_masyu'),
  'math_maze': $r('app.media.gico_math_maze'),
  'math_path': $r('app.media.gico_math_path'),
  'nonogram': $r('app.media.gico_nonogram'),
  'norinori': $r('app.media.gico_norinori'),
  'nurikabe': $r('app.media.gico_nurikabe'),
  'path_finder': $r('app.media.gico_path_finder'),
  'path_intersect': $r('app.media.gico_path_intersect'),
  'pipes': $r('app.media.gico_pipes'),
  'shikaku': $r('app.media.gico_shikaku'),
  'skyscrapers': $r('app.media.gico_skyscrapers'),
  'slide_puzzle': $r('app.media.gico_slide_puzzle'),
  'slitherlink': $r('app.media.gico_slitherlink'),
  'sudoku': $r('app.media.gico_sudoku'),
  'sum_snake': $r('app.media.gico_sum_snake'),
  'tangle_fix': $r('app.media.gico_tangle_fix'),
  'tapa': $r('app.media.gico_tapa'),
  'tenner_grid': $r('app.media.gico_tenner_grid'),
  'tents_and_trees': $r('app.media.gico_tents_and_trees'),
  'water_sort': $r('app.media.gico_water_sort'),
  'yajilin': $r('app.media.gico_yajilin'),
  'algebraic_balance': $r('app.media.gico_algebraic_balance'),
  'algebraic_inequality_solver': $r('app.media.gico_algebraic_inequality_solver'),
  'arithmetic_chain': $r('app.media.gico_arithmetic_chain'),
  'balance_scale': $r('app.media.gico_balance_scale'),
  'base_conversion_run': $r('app.media.gico_base_conversion_run'),
  'base_shift': $r('app.media.gico_base_shift'),
  'binary_code': $r('app.media.gico_binary_code'),
  'binary_matrix_rank': $r('app.media.gico_binary_matrix_rank'),
  'binary_scale_balance': $r('app.media.gico_binary_scale_balance'),
  'binomial_match': $r('app.media.gico_binomial_match'),
  'calculation_sprint': $r('app.media.gico_calculation_sprint'),
  'collatz': $r('app.media.gico_collatz'),
  'common_denominator': $r('app.media.gico_common_denominator'),
  'countdown_math': $r('app.media.gico_countdown_math'),
  'crypto_arithmetic': $r('app.media.gico_crypto_arithmetic'),
  'digit_swap_eq': $r('app.media.gico_digit_swap_eq'),
  'divisibility_dash': $r('app.media.gico_divisibility_dash'),
  'exponent_tower': $r('app.media.gico_exponent_tower'),
  'factor_finder': $r('app.media.gico_factor_finder'),
  'fibonacci_merge': $r('app.media.gico_fibonacci_merge'),
  'fraction_match': $r('app.media.gico_fraction_match'),
  'fraction_matcher': $r('app.media.gico_fraction_matcher'),
  'fractional_pizza': $r('app.media.gico_fractional_pizza'),
  'inequality_balance_ops': $r('app.media.gico_inequality_balance_ops'),
  'inequality_dash': $r('app.media.gico_inequality_dash'),
  'magic_squares': $r('app.media.gico_magic_squares'),
  'matrix_multiplier': $r('app.media.gico_matrix_multiplier'),
  'matrix_multiplier_match': $r('app.media.gico_matrix_multiplier_match'),
  'matrix_reasoning': $r('app.media.gico_matrix_reasoning'),
  'mental_abacus': $r('app.media.gico_mental_abacus'),
  'mental_calendar': $r('app.media.gico_mental_calendar'),
  'missing_operator': $r('app.media.gico_missing_operator'),
  'modular_clock_arithmetic': $r('app.media.gico_modular_clock_arithmetic'),
  'modulo_clock': $r('app.media.gico_modulo_clock'),
  'modulo_path': $r('app.media.gico_modulo_path'),
  'number_bonds': $r('app.media.gico_number_bonds'),
  'number_bonds_all': $r('app.media.gico_number_bonds_all'),
  'numerical_estimation': $r('app.media.gico_numerical_estimation'),
  'pattern_sequence_draw': $r('app.media.gico_pattern_sequence_draw'),
  'percentage_peak': $r('app.media.gico_percentage_peak'),
  'percentage_shopping': $r('app.media.gico_percentage_shopping'),
  'prime_factor_trees': $r('app.media.gico_prime_factor_trees'),
  'prime_gap_hunt': $r('app.media.gico_prime_gap_hunt'),
  'prime_hunter': $r('app.media.gico_prime_hunter'),
  'pythagorean_triple_builder': $r('app.media.gico_pythagorean_triple_builder'),
  'quick_math': $r('app.media.gico_quick_math'),
  'radical_roots': $r('app.media.gico_radical_roots'),
  'roman_arithmetic': $r('app.media.gico_roman_arithmetic'),
  'sequence_sleuth': $r('app.media.gico_sequence_sleuth'),
  'sequence_stack': $r('app.media.gico_sequence_stack'),
  'set_theory_venn': $r('app.media.gico_set_theory_venn'),
  'sum_pyramid': $r('app.media.gico_sum_pyramid'),
  'target_10': $r('app.media.gico_target_10'),
  'target_number': $r('app.media.gico_target_number'),
  'unit_converter_pro': $r('app.media.gico_unit_converter_pro'),
  'vector_dot_product': $r('app.media.gico_vector_dot_product'),
  'vector_grid_alignment': $r('app.media.gico_vector_grid_alignment'),
  'vektor_vector': $r('app.media.gico_vektor_vector'),
  'venn_numbers': $r('app.media.gico_venn_numbers'),
  'associative_pairs': $r('app.media.gico_associative_pairs'),
  'attentional_blink': $r('app.media.gico_attentional_blink'),
  'attentional_blink_probe': $r('app.media.gico_attentional_blink_probe'),
  'card_counting_memory': $r('app.media.gico_card_counting_memory'),
  'change_blindness': $r('app.media.gico_change_blindness'),
  'choice_reaction_time': $r('app.media.gico_choice_reaction_time'),
  'color_word_match_up': $r('app.media.gico_color_word_match_up'),
  'conjunction_search': $r('app.media.gico_conjunction_search'),
  'continuous_recognition': $r('app.media.gico_continuous_recognition'),
  'corsi_backward_span': $r('app.media.gico_corsi_backward_span'),
  'corsi_blocks': $r('app.media.gico_corsi_blocks'),
  'counting_span': $r('app.media.gico_counting_span'),
  'd2_attention': $r('app.media.gico_d2_attention'),
  'delayed_match_sample': $r('app.media.gico_delayed_match_sample'),
  'digit_span_reverse': $r('app.media.gico_digit_span_reverse'),
  'divided_attention': $r('app.media.gico_divided_attention'),
  'dnms': $r('app.media.gico_dnms'),
  'double_n_back': $r('app.media.gico_double_n_back'),
  'dual_coding': $r('app.media.gico_dual_coding'),
  'dual_task_memory': $r('app.media.gico_dual_task_memory'),
  'dynamic_salience': $r('app.media.gico_dynamic_salience'),
  'event_timeline_memory': $r('app.media.gico_event_timeline_memory'),
  'face_name_association': $r('app.media.gico_face_name_association'),
  'face_trait_association': $r('app.media.gico_face_trait_association'),
  'feature_matrix_recall': $r('app.media.gico_feature_matrix_recall'),
  'feature_matrix_recall_all': $r('app.media.gico_feature_matrix_recall_all'),
  'flanker_test': $r('app.media.gico_flanker_test'),
  'frequency_tap': $r('app.media.gico_frequency_tap'),
  'ghost_tap': $r('app.media.gico_ghost_tap'),
  'go_no_go': $r('app.media.gico_go_no_go'),
  'grocery_list': $r('app.media.gico_grocery_list'),
  'mandala_recall': $r('app.media.gico_mandala_recall'),
  'memory_matrix': $r('app.media.gico_memory_matrix'),
  'memory_palace': $r('app.media.gico_memory_palace'),
  'multiple_object_tracking': $r('app.media.gico_multiple_object_tracking'),
  'n_back': $r('app.media.gico_n_back'),
  'narrative_recall': $r('app.media.gico_narrative_recall'),
  'negative_space_detection': $r('app.media.gico_negative_space_detection'),
  'object_displacement': $r('app.media.gico_object_displacement'),
  'object_shuffle': $r('app.media.gico_object_shuffle'),
  'odd_even_flash': $r('app.media.gico_odd_even_flash'),
  'operation_span': $r('app.media.gico_operation_span'),
  'peripheral_focus': $r('app.media.gico_peripheral_focus'),
  'posner_spatial_cueing': $r('app.media.gico_posner_spatial_cueing'),
  'probe_digit_span': $r('app.media.gico_probe_digit_span'),
  'reading_span': $r('app.media.gico_reading_span'),
  'reflex_tap': $r('app.media.gico_reflex_tap'),
  'relational_memory': $r('app.media.gico_relational_memory'),
  'reverse_stroop': $r('app.media.gico_reverse_stroop'),
  'rhythm_master': $r('app.media.gico_rhythm_master'),
  'rule_switcher': $r('app.media.gico_rule_switcher'),
  'running_memory_span': $r('app.media.gico_running_memory_span'),
  'sdmt': $r('app.media.gico_sdmt'),
  'shell_game': $r('app.media.gico_shell_game'),
  'sopt': $r('app.media.gico_sopt'),
  'spatial_cabinet_memory': $r('app.media.gico_spatial_cabinet_memory'),
  'spotlight_track': $r('app.media.gico_spotlight_track'),
  'staircase_memory': $r('app.media.gico_staircase_memory'),
  'stop_signal': $r('app.media.gico_stop_signal'),
  'stroop_number_size': $r('app.media.gico_stroop_number_size'),
  'stroop_test': $r('app.media.gico_stroop_test'),
  'subitizing_rush': $r('app.media.gico_subitizing_rush'),
  'switch_task': $r('app.media.gico_switch_task'),
  'symbol_digit_assoc': $r('app.media.gico_symbol_digit_assoc'),
  'symbol_logic': $r('app.media.gico_symbol_logic'),
  'symbolic_flanker': $r('app.media.gico_symbolic_flanker'),
  'task_switching': $r('app.media.gico_task_switching'),
  'trail_making': $r('app.media.gico_trail_making'),
  'vigilance_task': $r('app.media.gico_vigilance_task'),
  'visual_crowding_acuity': $r('app.media.gico_visual_crowding_acuity'),
  'visual_search': $r('app.media.gico_visual_search'),
  'visual_search_conjunction': $r('app.media.gico_visual_search_conjunction'),
  'wisconsin_card_sorting': $r('app.media.gico_wisconsin_card_sorting'),
  'word_pair_associate_memory': $r('app.media.gico_word_pair_associate_memory'),
  'affix_factory': $r('app.media.gico_affix_factory'),
  'anagram_definition': $r('app.media.gico_anagram_definition'),
  'category_fluency': $r('app.media.gico_category_fluency'),
  'chalk_and_talk': $r('app.media.gico_chalk_and_talk'),
  'chimp_test': $r('app.media.gico_chimp_test'),
  'cognate_catch': $r('app.media.gico_cognate_catch'),
  'consonant_reconstruct': $r('app.media.gico_consonant_reconstruct'),
  'context_clues': $r('app.media.gico_context_clues'),
  'conundrum_anagram': $r('app.media.gico_conundrum_anagram'),
  'crossword': $r('app.media.gico_crossword'),
  'cryptogram': $r('app.media.gico_cryptogram'),
  'definition_dash': $r('app.media.gico_definition_dash'),
  'etymology_origin': $r('app.media.gico_etymology_origin'),
  'etymon_oddball': $r('app.media.gico_etymon_oddball'),
  'find_word': $r('app.media.gico_find_word'),
  'grammar_police': $r('app.media.gico_grammar_police'),
  'grammar_sort': $r('app.media.gico_grammar_sort'),
  'homophone_hunt': $r('app.media.gico_homophone_hunt'),
  'letter_bridge': $r('app.media.gico_letter_bridge'),
  'letter_cancellation': $r('app.media.gico_letter_cancellation'),
  'letter_frequency_scan': $r('app.media.gico_letter_frequency_scan'),
  'letter_grid_swapper': $r('app.media.gico_letter_grid_swapper'),
  'missing_vowels': $r('app.media.gico_missing_vowels'),
  'one_letter_shift': $r('app.media.gico_one_letter_shift'),
  'oxymoron_hunt': $r('app.media.gico_oxymoron_hunt'),
  'palindrome_builder': $r('app.media.gico_palindrome_builder'),
  'pangram_sprint': $r('app.media.gico_pangram_sprint'),
  'portmanteau_split': $r('app.media.gico_portmanteau_split'),
  'rhyme_master': $r('app.media.gico_rhyme_master'),
  'semantic_association': $r('app.media.gico_semantic_association'),
  'semantic_distance': $r('app.media.gico_semantic_distance'),
  'semantic_link': $r('app.media.gico_semantic_link'),
  'sentence_unscramble': $r('app.media.gico_sentence_unscramble'),
  'silent_letter_search': $r('app.media.gico_silent_letter_search'),
  'spelling_sprint': $r('app.media.gico_spelling_sprint'),
  'spoonerism_solver': $r('app.media.gico_spoonerism_solver'),
  'story_builder': $r('app.media.gico_story_builder'),
  'syllable_stack': $r('app.media.gico_syllable_stack'),
  'typing_speed': $r('app.media.gico_typing_speed'),
  'typoglycemia_decoder': $r('app.media.gico_typoglycemia_decoder'),
  'verbal_analogies': $r('app.media.gico_verbal_analogies'),
  'vocabulary_builder': $r('app.media.gico_vocabulary_builder'),
  'vowel_reconstruct': $r('app.media.gico_vowel_reconstruct'),
  'word_association_recall': $r('app.media.gico_word_association_recall'),
  'word_grid_connection': $r('app.media.gico_word_grid_connection'),
  'word_ladder': $r('app.media.gico_word_ladder'),
  'word_ladder_step': $r('app.media.gico_word_ladder_step'),
  'word_mastermind': $r('app.media.gico_word_mastermind'),
  'word_scramble': $r('app.media.gico_word_scramble'),
  'word_search': $r('app.media.gico_word_search'),
  'word_snake_trail': $r('app.media.gico_word_snake_trail'),
  'word_surge': $r('app.media.gico_word_surge'),
  'word_wheel': $r('app.media.gico_word_wheel'),
  'ab_reversal_oddball': $r('app.media.gico_ab_reversal_oddball'),
  'action_sequence_recall': $r('app.media.gico_action_sequence_recall'),
  'angle_finder': $r('app.media.gico_angle_finder'),
  'area_perimeter_match': $r('app.media.gico_area_perimeter_match'),
  'binary_matrix_rank_all': $r('app.media.gico_binary_matrix_rank_all'),
  'blink_detector': $r('app.media.gico_blink_detector'),
  'block_count_3d': $r('app.media.gico_block_count_3d'),
  'block_stacking_physics': $r('app.media.gico_block_stacking_physics'),
  'box_completion': $r('app.media.gico_box_completion'),
  'chain_reaction': $r('app.media.gico_chain_reaction'),
  'circuit_connect': $r('app.media.gico_circuit_connect'),
  'classic_maze': $r('app.media.gico_classic_maze'),
  'color_match': $r('app.media.gico_color_match'),
  'color_maze_nav': $r('app.media.gico_color_maze_nav'),
  'compass_maze': $r('app.media.gico_compass_maze'),
  'complex_folding_nets': $r('app.media.gico_complex_folding_nets'),
  'counting_sheep': $r('app.media.gico_counting_sheep'),
  'cross_section_slice': $r('app.media.gico_cross_section_slice'),
  'cryptogram_all': $r('app.media.gico_cryptogram_all'),
  'cube_net_fold': $r('app.media.gico_cube_net_fold'),
  'directions_recall': $r('app.media.gico_directions_recall'),
  'distractor_matrix': $r('app.media.gico_distractor_matrix'),
  'einstein_riddle': $r('app.media.gico_einstein_riddle'),
  'fact_binder': $r('app.media.gico_fact_binder'),
  'focus_tunnel': $r('app.media.gico_focus_tunnel'),
  'gear_rotation': $r('app.media.gico_gear_rotation'),
  'gear_train_direction': $r('app.media.gico_gear_train_direction'),
  'geometric_vision': $r('app.media.gico_geometric_vision'),
  'graph_coordinate_plot': $r('app.media.gico_graph_coordinate_plot'),
  'gravity_sort': $r('app.media.gico_gravity_sort'),
  'grid_displacement': $r('app.media.gico_grid_displacement'),
  'hue_sort': $r('app.media.gico_hue_sort'),
  'interlock_puzzle': $r('app.media.gico_interlock_puzzle'),
  'laser_link': $r('app.media.gico_laser_link'),
  'laser_reflect': $r('app.media.gico_laser_reflect'),
  'logical_syllogisms': $r('app.media.gico_logical_syllogisms'),
  'math_guess': $r('app.media.gico_math_guess'),
  'maze_nav_3d': $r('app.media.gico_maze_nav_3d'),
  'mental_mapping': $r('app.media.gico_mental_mapping'),
  'mental_rotation': $r('app.media.gico_mental_rotation'),
  'mirror_image': $r('app.media.gico_mirror_image'),
  'mirror_maze': $r('app.media.gico_mirror_maze'),
  'mirror_tracing': $r('app.media.gico_mirror_tracing'),
  'multi_track_counter': $r('app.media.gico_multi_track_counter'),
  'navon_hierarchical': $r('app.media.gico_navon_hierarchical'),
  'odd_one_out': $r('app.media.gico_odd_one_out'),
  'odd_rotation': $r('app.media.gico_odd_rotation'),
  'orbit_tap': $r('app.media.gico_orbit_tap'),
  'paper_folding': $r('app.media.gico_paper_folding'),
  'path_recall': $r('app.media.gico_path_recall'),
  'perspective_shift_view': $r('app.media.gico_perspective_shift_view'),
  'perspective_taking': $r('app.media.gico_perspective_taking'),
  'pixel_mimic': $r('app.media.gico_pixel_mimic'),
  'polyomino_tiling': $r('app.media.gico_polyomino_tiling'),
  'room_inspector': $r('app.media.gico_room_inspector'),
  'rotating_maze': $r('app.media.gico_rotating_maze'),
  'shadow_pivot': $r('app.media.gico_shadow_pivot'),
  'shape_shifter': $r('app.media.gico_shape_shifter'),
  'silhouette_match': $r('app.media.gico_silhouette_match'),
  'silhouette_match_ortho': $r('app.media.gico_silhouette_match_ortho'),
  'simon_command': $r('app.media.gico_simon_command'),
  'simon_sequence': $r('app.media.gico_simon_sequence'),
  'source_monitoring': $r('app.media.gico_source_monitoring'),
  'spatial_conflict': $r('app.media.gico_spatial_conflict'),
  'sternberg_task': $r('app.media.gico_sternberg_task'),
  'symmetry': $r('app.media.gico_symmetry'),
  'symmetry_span': $r('app.media.gico_symmetry_span'),
  'tangram': $r('app.media.gico_tangram'),
  'temporal_order': $r('app.media.gico_temporal_order'),
  'temporal_order_judgment': $r('app.media.gico_temporal_order_judgment'),
  'topology': $r('app.media.gico_topology'),
  'tower_of_hanoi': $r('app.media.gico_tower_of_hanoi'),
  'tower_of_london': $r('app.media.gico_tower_of_london'),
  'trace_path': $r('app.media.gico_trace_path'),
  'triple_sequence': $r('app.media.gico_triple_sequence'),
  'triplets_logic': $r('app.media.gico_triplets_logic'),
  'visual_search_all': $r('app.media.gico_visual_search_all'),
  'visual_statistical_learning': $r('app.media.gico_visual_statistical_learning'),
  'wireframe_3d_rotation': $r('app.media.gico_wireframe_3d_rotation'),
};

/** 取某款游戏的图标资源；查不到返回 undefined（调用方自己兜底） */
export function iconOf(id: string): Resource | undefined {
  return ICON_MAP[id];
}

/**
 * ★ 2026-11-08（ai-fixer-a）**图标固定盒尺寸**
 *   背景：emoji 的行盒由系统字体决定（Apple Color Emoji = 1.30em，Noto 略不同），
 *   放在「和文字/数字同一行」的 Row 里时，视觉重心会差 1~2vp（判据 305 的 offset 补偿就是为此）。
 *   ⇒ 统一盒 = `字号 × 1.35`（≥1.30em 行盒 ⇒ 不竖切；advance 实测 1.00em ⇒ 不会挤字）。
 *   ⚠️ 只给「和文字同排」的图标用；Column 里的插画 emoji 不需要（也不会因此变好看）。
 *   ⚠️ games/ 下的文件历史上不 import 本文件（避免循环依赖），那边沿用字面量。
 */
export class IconSize {
  /** 由字号算图标盒边长（vp） */
  static of(fontSize: number): number {
    return Math.round(fontSize * 1.35);
  }
}

/**
 * ★ 按 id 记忆化卡片底色
 *
 * ⚠️ 本块依赖 `ACCENT_TAG` / `ACCENT_DEEP_TAG`（来自 GameRegistry）—— 别删那两个 import。
 *
 * `colorOf(this.meta)` 每次返回同一个字符串，`@Prop` 值比较不会触发重渲染；
 * 但它在 build 里被调 354 次、每次进一次函数调用。这里用一张表降到一次查表，
 * 顺带保证**同一款游戏永远拿到同一个字符串**（ArkUI 的 @Prop 才认"没变"）。
 */
const CARD_COLOR: Record<string, string> = {};

export function cardColorOf(g: GameMeta): string {
  // ★ 2026-10-13（P5 · i18n-theme 加，勿删）：59 款"跟随主题色"的卡片**不能进缓存** ——
  //   缓存会把主题色冻在第一次取色的那一刻，用户改色后它们永远是旧色。
  if (g.color === ACCENT_TAG || g.color === ACCENT_DEEP_TAG) {
    return colorOf(g);
  }
  const hit: string | undefined = CARD_COLOR[g.id];
  if (hit !== undefined) {
    return hit;
  }
  const c: string = colorOf(g);
  CARD_COLOR[g.id] = c;
  return c;
}
// ─── ICON_MAP:END ───

/** ───────────── 连胜火焰 ───────────── */
@Component
export struct StreakFlame {
  @Prop streak: number = 0;
  @Prop theme: Theme = Theme.light();
  @State pulse: number = 1;
  /** ★ 2026-10-13（P4）：语言依赖 —— 只调 TN() 不读 langCode 的话，换语言这行不会重建 */
  @StorageProp('lang') langCode: string = 'zh';

  private tn(zh: string, en: string, n: number, f1?: string, f2?: string, f5?: string): string {
    const observed: string = this.langCode;
    return TN(zh, en, n, f1, f2, f5);   // ★ 复数透传（不传则退回旧行为）
  }

  aboutToAppear(): void {
    if (this.streak > 0) {
      // 连续缩放脉冲：1.0 ↔ 1.08，1200ms 一轮
      animateTo({
        duration: 1200,
        curve: Curve.EaseInOut,
        iterations: -1,
        playMode: PlayMode.Alternate
      }, () => {
        this.pulse = 1.08;
      });
    }
  }

  build() {
    Row({ space: Space.xs }) {
      Image($r('app.media.ui_flame'))
        .accessibilityLevel('no')
        .width(IconSize.of(FontSize.lg)).height(IconSize.of(FontSize.lg)).objectFit(ImageFit.Contain)
        // ★ 2026-11-07 emoji 固定盒子：lg=18 ⇒ 24×24（1.33em，≥ 1.30em 行盒；advance 实测 1.00em）
        .width(24).height(24)
        .scale({ x: this.pulse, y: this.pulse })
      Text(this.tn('{n} 天', '{n} days', this.streak, '{n} день', '{n} дня', '{n} дней'))
        .fontSize(FontSize.sm)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.streak > 0 ? Palette.orange : this.theme.inkFaint)
    }
    .padding({ left: Space.sm, right: Space.sm, top: Space.xs, bottom: Space.xs })
    .backgroundColor(this.streak > 0 ? '#1AF59E0B' : this.theme.surfaceAlt)
    .borderRadius(Radius.full)
  }
}

/** ───────────── 等级头卡 ───────────── */
@Component
export struct LevelHeader {
  /** ★ 2026-11-07 判据 1782：剥掉译文**首尾**装饰符号（✅⭕❌▲▼△▽）。配套见下方同名版本。 */
  private stripEdgeMark(s: string): string {
    const marks: string = '✅⭕❌▲▼△▽ ';
    let t: string = s;
    while (t.length > 0 && marks.indexOf(t.charAt(0)) >= 0) {
      t = t.substring(1);
    }
    while (t.length > 0 && marks.indexOf(t.charAt(t.length - 1)) >= 0) {
      t = t.substring(0, t.length - 1);
    }
    return t;
  }

  @StorageProp('xp') xp: number = 0;
  @StorageProp('level') level: number = 1;
  @StorageProp('superStreak') streak: number = 0;
  @StorageProp('solvedToday') solvedToday: boolean = false;
  @StorageProp('totalSolved') totalSolved: number = 0;
  /**
   * 界面模式（normal / elder / simple）。
   * ★★★ 2026-11-07 布局审计（S-05）：`flamesBelow()` 要按「大字模式 + 窄屏」决定火焰是否换行。
   *   本组件此前**没有 uiMode 观察源**，只按宽度判断的话，正常档 360vp 也会被换行（它其实够用：
   *   文字列 137vp）。有了这个观察源才能只在 elder 下换，正常档保持"火焰贴右"的紧凑观感。
   */
  @StorageProp('uiMode') uiMode: string = 'normal';
  // ★ 2026-10-13（P4/P5）：等级称号、进度文案、打卡文案都要跟语言；徽章/进度条要跟主题色
  @StorageProp('lang') langCode: string = 'zh';
  @StorageProp('accent') accentId: string = Palette.primary;
  @Prop theme: Theme = Theme.light();

  /** 取当前语言的文案（读一次 langCode 建立 ArkUI 依赖） */
  private t(zh: string, en: string): string {
    const observed: string = this.langCode;
    return L(zh, en);
  }

  /** 带数字的整句模板（语序随语言变，别在调用点拼片段） */
  private tn(zh: string, en: string, n: number, f1?: string, f2?: string, f5?: string): string {
    const observed: string = this.langCode;
    return TN(zh, en, n, f1, f2, f5);   // ★ 复数透传（不传则退回旧行为）
  }

  /** 当前主题色（id 可能是 'system'，一律走 Accent 解析） */
  private accentColor(): string {
    const observed: string = this.accentId;
    return Accent.color(this.accentId);
  }

  /**
   * 当前等级内进度。
   * ★ 2026-11-25（P0）：原来这里用 2.04 指数自算，而等级由 LevelCurve（EXP=1.3）算
   *   ⇒ 首页/统计页的等级卡每次都自相矛盾（等级 LV10 却写「再攒 9164 点」，进度条 0%）。
   *   统一走 LevelCurve，别再各算一套。
   */
  private progress(): number {
    return LevelCurve.progress(this.xp);
  }

  private toNext(): number {
    if (this.level >= LevelCurve.MAX_LEVEL) {
      return 0;
    }
    return Math.max(0, LevelCurve.xpForLevel(LevelCurve.levelOf(this.xp) + 1) - this.xp);
  }

  /**
   * 火焰（连胜徽章）是否要**单独占一行**。
   *
   * ★★★ 2026-11-07 布局审计（S-05）：大字模式 + 窄屏时，徽章(74) + 间距(24) + 火焰(≈101.5)
   *   会把文字列挤到 ≈40.5vp（360vp：卡内 240 − 74 − 24 − 101.5）。
   *   标题是 4 个汉字（`FontSize.lg=24` ⇒ 96vp）、通关数「通关 571 局」（`xs=18` ⇒ ≈85vp）
   *   ⇒ 即使补了 Ellipsis 也只能显示「新…」「通…」，信息等于没有 —— 截断体面 ≠ 信息还在。
   *   ⇒ 把火焰挪到下一行：文字列回到 `240 − 74 − 24 = 142vp`，两者都放得下，且**不需要缩字号**
   *     （缩到能塞进 40.5vp 需 ≤10vp/字，与大字模式「字放大 25~42%」的目的直接矛盾）。
   *   ⚠️ 阈值 440：elder 下 440vp 时文字列 ≈120.5vp（标题 96 / 通关数 85 / 5 位数 107 都够），
   *     所以只在 **< 440** 换行；宽屏保持原样（火焰贴右更紧凑）。
   *   ⚠️ 手表/极小屏本来就走「火焰另起一行」那一支（`isWatch() || tinyScreen()`），这里一并返回 true，
   *     保证「常规分支」不会在那些设备上误把火焰塞回同一行。
   */
  private flamesBelow(): boolean {
    if (Bp.isWatch() || Bp.tinyScreen()) {
      return true;
    }
    return this.uiMode === 'elder' && Bp.width < 440;
  }

  build() {
    Column({ space: Space.md }) {
      // ★★★ 2026-11-04（第 1257 轮）**233×233 上「新手上路」逐字竖排的真根因**
      //   前两轮我改的是 `StatsTab.heroCard`，**改错了组件**（判据 687）：
      //     统计页顶部的 LV 卡其实是本组件的 `LevelHeader()`（StatsTab.build 第一个调用），
      //     而 heroCard 在它下面、屏幕上根本看不到。
      //   本组件真根因（几何实测，699×699 = 233 vp）：
      //     Row 153 vp = Stack(56) + margin(16) + **Column(6)** + StreakFlame(**75**)
      //     ⇒ Column 只剩 6 vp ⇒ `FontSize.lg`(18vp) 的标题每行放半个字 ⇒ 逐字竖排
      //   修法：**极小屏把 StreakFlame 挪到下一行**（不删，只是换行），
      //     ⇒ Row 只剩 Stack + Column ⇒ Column 拿到 ~81 vp ⇒ 4 个汉字放得下。
      //   同时给标题 `.width('100%')` + `.maxLines(1)` 作第二道保险。
        // ★★★ 2026-11-04（第 1272 轮）**195×195 上标题被截断成「新手」两个字**
        //   上一轮（1257）把 StreakFlame 挪到第二行，解决了 233 的逐字竖排；
        //   但 195 上标题仍然只显示 2 个字 ⇒ 真因是**双重 padding 吃掉了宽度**：
        //     StatsTab 的 Column `.padding({left/right: Space.lg})` = 20 vp 每边
        //     + LevelHeader 自己 `.padding(Space.lg)`     = 20 vp 每边
        //     ⇒ 每边 **40 vp** ⇒ 585 px 屏幕只剩 **345 px** 给第一行
        //     ⇒ 徽章 168 + margin 48 = 216 ⇒ 标题只剩 **129 px = 2 个字**
        //   修法：**极小屏改成竖排**（徽章居中、标题/副标题全宽居中、火焰在下）
        //     ⇒ 标题拿到 **345 px 全宽** ⇒ 4 个汉字（216 px）放得下
        //   ⚠️ 不改 padding 是因为它同时决定卡片的内边距观感（判据：一次改一处）。
        // ★★★ 2026-11-04（第 1272 轮）**195×195 上标题被截断成「新手」两个字**
        //   【根因】双重 padding：
        //     StatsTab 的 Column `.padding({left/right: Space.lg})` = 20 vp 每边
        //     + LevelHeader 自己 `.padding(Space.lg)`            = 20 vp 每边
        //     ⇒ 每边 **40 vp** ⇒ 585 px 屏幕只剩 **345 px** 给第一行
        //     ⇒ 徽章 168 + margin 48 = 216 ⇒ 标题只剩 **129 px = 2 个字**
        //   【排除竖排】第 1272 轮先试过竖排 ⇒ 徽章 168 + 标题 63 + 副标题 30
        //     = **261 px > 卡片高 192 px** ⇒ 标题被推出卡片（判据 723）
        //   【最终修法】按屏高分三档：
        //     · `tinyWatch()`（高 < 210 ⇒ **195**）⇒ 紧凑横排：徽章 40vp + 标题 sm
        //       可用 345 px，需 120 + 24 + 168 = **312 px** ✅
        //     · `isWatch() || tinyScreen()`（**233** 等）⇒ 徽章 56 + 标题 lg
        //       （第 1258 轮真机已验证 **243×63**）✅
        //     · 其余 ⇒ 原样横排（火焰在同一行）
        if (Bp.tinyWatch()) {
          // ── 195×195：紧凑横排 ──
          Row() {
            Stack() {
              Circle({ width: 40, height: 40 })
                .fill(this.accentColor())
                .shadow(Shadow.card)
              Column() {
                Text('LV').fontSize(FontSize.xxs).fontColor(Accent.inkOn(this.accentColor()))
                Text(Digits(String(this.level), this.langCode))
                  .fontSize(FontSize.sm)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(Accent.inkOn(this.accentColor()))
              }
            }
            .width(40).height(40)

            Column({ space: Space.xs }) {
              Text(this.titleForLevel())
                .fontSize(FontSize.sm)
                .fontWeight(FontWeight.Bold)
                .fontColor(this.theme.ink)
                .width('100%')
                .maxLines(1)
                // ★★★ 2026-11-07 溢出审计：段位名 `maxLines(1)` 必须配 textOverflow ——
                //   俄语「Мастер головоломок」18 字符 @fs18 ≈200vp，而 233 上这列只有 ~81vp
                //   （`Common.ets:510-520` 实测），不配就硬切。
                .textOverflow({ overflow: TextOverflow.Ellipsis })
              Text(this.tn('通关 {n} 局', 'Cleared {n}', this.totalSolved))
                .fontSize(FontSize.xxs)
                .fontColor(this.theme.inkFaint)
                .width('100%')
                .maxLines(1)
                // ★★★ 2026-11-07 溢出审计：`maxLines(1)` **必须**配 textOverflow，
                //   否则多出来的部分被硬切、连省略号都没有（奥森报的「文字错位」）。
                //   德语 `{n} Runden geschafft` 20 字符 ≈143vp，而三标签全亮时这里只剩 ~30vp。
                .textOverflow({ overflow: TextOverflow.Ellipsis })
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)
            .margin({ start: LengthMetrics.vp(Space.xs) })
          }
          .width('100%')

          // ★★★ 判据 724（第 1273 轮）：**极小屏的降级优先级**
          //   195 上实测：徽章 40vp(120px) + 火焰芯片 ~75vp(225px) = **345px**
          //     ⇒ 正好等于第一行可用宽度 ⇒ **标题会是 0 px**
          //   而把火焰放到第二行 ⇒ 卡片高 192px 装不下（判据 723）
          //   ⇒ 三级优先级：**标题 > 副标题 > 装饰性芯片**
          //     195×195 上**不显示火焰**（连胜天数在统计页下方另有展示）
          //   ⚠️ 这是「有意的降级」，不是「漏了」——判据 ④ 要求按"玩家看到什么"验收
        } else if (Bp.isWatch() || Bp.tinyScreen()) {
          // ── 233 等小屏：徽章 56 + 标题 lg（真机已验证 243×63）──
          Row() {
            Stack() {
              Circle({ width: 56, height: 56 })
                .fill(this.accentColor())
                .shadow(Shadow.card)
              Column() {
                Text('LV').fontSize(FontSize.xxs).fontColor(Accent.inkOn(this.accentColor()))
                Text(Digits(String(this.level), this.langCode))
                  .fontSize(FontSize.xl)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(Accent.inkOn(this.accentColor()))
              }
            }
            .width(Cell.of(56)).height(Cell.of(56))

            Column({ space: Space.xs }) {
              Text(this.titleForLevel())
                .fontSize(FontSize.lg)
                .fontWeight(FontWeight.Bold)
                .fontColor(this.theme.ink)
                .width('100%')
                .maxLines(1)
                // ★★★ 2026-11-07 溢出审计：段位名必须配 textOverflow，
                //   否则俄语 18 字符在西里尔下会被硬切（无省略号）。
                .textOverflow({ overflow: TextOverflow.Ellipsis })
              Text(this.tn('通关 {n} 局', 'Cleared {n}', this.totalSolved))
                .fontSize(FontSize.xs)
                .fontColor(this.theme.inkFaint)
                .width('100%')
                .maxLines(1)
                // ★★★ 2026-11-07 溢出审计：同上，maxLines 必须有 textOverflow
                //   （德语 20 字符 ≈143vp；俄语 ≈161vp）
                .textOverflow({ overflow: TextOverflow.Ellipsis })
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)
            .margin({ start: LengthMetrics.vp(Space.md) })
          }
          .width('100%')

          Row() {
            Blank()
            StreakFlame({ streak: this.streak, theme: this.theme })
          }
          .width('100%')
        } else {
          // ── 常规：火焰在同一行 ──
          Row() {
            Stack() {
              Circle({ width: 56, height: 56 })
                .fill(this.accentColor())
                .shadow(Shadow.card)
              Column() {
                Text('LV').fontSize(FontSize.xxs).fontColor(Accent.inkOn(this.accentColor()))
                Text(Digits(String(this.level), this.langCode))
                  .fontSize(FontSize.xl)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(Accent.inkOn(this.accentColor()))
              }
            }
            .width(Cell.of(56)).height(Cell.of(56))

            Column({ space: Space.xs }) {
              Text(this.titleForLevel())
                .fontSize(FontSize.lg)
                .fontWeight(FontWeight.Bold)
                .fontColor(this.theme.ink)
                .width('100%')
                .maxLines(1)
                // ★★★ 2026-11-07 溢出审计：段位名必须配 textOverflow，
                //   否则俄语 18 字符在西里尔下会被硬切（无省略号）。
                .textOverflow({ overflow: TextOverflow.Ellipsis })
              Text(this.tn('通关 {n} 局', 'Cleared {n}', this.totalSolved))
                .fontSize(FontSize.xs)
                .fontColor(this.theme.inkFaint)
                .width('100%')
                // ★ 2026-12-02：德语「0 Runden geschafft」在常规布局下被卡片分栏
                //   压到 ~114vp 宽、单行只显示「0 Runden ...」⇒ 允许两行（19 字符可分行放下）。
                .maxLines(2)
                // ★★★ 2026-11-07 溢出审计：同上，maxLines 必须有 textOverflow
                //   （德语 20 字符 ≈143vp；俄语 ≈161vp）
                .textOverflow({ overflow: TextOverflow.Ellipsis })
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)
            .margin({ start: LengthMetrics.vp(Space.md) })

            // ★★★ 2026-11-07 布局审计（S-05）：窄屏大字模式下「火焰」换到下一行。
            //   实测 elder + 360vp：卡内 240 − 徽章 74 − 间距 24 − 火焰 ≈101.5 ⇒ 文字列只剩 **≈40.5vp**，
            //   而标题是 4 个汉字（lg=24 ⇒ 96vp）、通关数是「通关 571 局」（xs=18 ⇒ ≈85vp）
            //   ⇒ 配了 Ellipsis 也只显示「新…」「通…」，信息等于没有。
            //   ⇒ 火焰本行不画、挪到下一行（照抄 1257 轮在 233×233 上的做法），
            //     文字列回到 240 − 74 − 24 = **142vp**，标题/通关数/5 位数全部放得下（零缩字号）。
            if (!this.flamesBelow()) {
              StreakFlame({ streak: this.streak, theme: this.theme })
            }
          }
          .width('100%')

          if (this.flamesBelow()) {
            Row() {
              Blank()
              StreakFlame({ streak: this.streak, theme: this.theme })
            }
            .width('100%')
          }
        }

      // XP 进度条
      Column({ space: Space.xs }) {
        Row() {
          Text(this.level >= LevelCurve.MAX_LEVEL
            ? this.t('满级', 'Max')
            : this.tn('再攒 {n} 点经验就升级', '{n} XP to next level', this.toNext(),
              'Ещё {n} опыт до уровня', 'Ещё {n} опыта до уровня', 'Ещё {n} опыта до уровня'))
            .fontSize(FontSize.xxs)
            .fontColor(this.theme.inkFaint)
          Blank()
          // ★★★ 2026-10-16 BUG #25 收尾：统计页/游戏页顶部的百分比是【这个共用组件】画的
        //   （我在 StatsTab 里改的是另一处 ⇒ 实拍不变 ⇒ 靠「代码对但界面不变」定位到真凶）
        Text(Digits(String(Math.round(this.progress() * 100)), this.langCode) + '%')
            .fontSize(FontSize.xxs)
            .fontColor(Accent.textOn(this.theme.isDark, this.accentColor()))
            .fontWeight(FontWeight.Bold)
        }
        .width('100%')

        Stack({ alignContent: Alignment.Start }) {
          Row()
            .width('100%').height(8)
            .backgroundColor(this.theme.line)
            .borderRadius(Radius.full)
          Row()
            .width((this.progress() * 100) + '%')
            .height(8)
            .backgroundColor(this.accentColor())
            .borderRadius(Radius.full)
            .animation({ duration: Motion.slow, curve: Motion.spring() })
        }
        .width('100%').height(8)
      }
      .width('100%')

      // 今日打卡状态
      Row({ space: Space.xs }) {
        // ★★★ 2026-11-07 **判据 1782 + 渲染路径一致性**：
        //   `今日已打卡`/`还没玩` 的 10 语言**字典译文自带 ✅/⭕**，但 `this.t(zh, en)` 的三条路径里
        //   **zh 返回原词、en 返回入参** —— 两者都不带符号 ⇒ 只有切到那 10 种语言才冒出来。
        //   ⇒ 正确做法：**组件两种状态都自己画符号**，并**剥掉译文首尾符号** ⇒ 11 语言一致。
        Text(this.solvedToday ? '✅' : '⭕').fontSize(FontSize.md)
        Text(this.stripEdgeMark(this.solvedToday ? TG('今日已打卡')
                              : TG('今日还没通关 · 通关即打卡')))
          .fontSize(FontSize.xs)
          .fontColor(this.solvedToday ? Palette.emerald : this.theme.inkSoft)
      }
      .width('100%')
      .padding(Space.sm)
      .backgroundColor(this.solvedToday ? '#1410B981' : this.theme.surfaceAlt)
      .borderRadius(Radius.sm)
    }
    .width('100%')
    .padding(Space.lg)
    .backgroundColor(this.theme.surface)
    .borderRadius(Radius.lg)
    .shadow(Shadow.card)
  }

  private titleForLevel(): string {
    const l: number = this.level;
    if (l >= 60) {
      return this.t('游戏宗师', 'Grandmaster');
    }
    if (l >= 40) {
      return this.t('解谜高手', 'Puzzle Master');
    }
    if (l >= 25) {
      return this.t('益智达人', 'Puzzle Pro');
    }
    if (l >= 15) {
      return this.t('小有所成', 'Getting Somewhere');
    }
    if (l >= 8) {
      return this.t('渐入佳境', 'In the Groove');
    }
    if (l >= 3) {
      return this.t('初窥门径', 'First Steps');
    }
    return this.t('新手上路', 'Newcomer');
  }
}

// ════════════════════════════════════════════════════════════════════════════
//  卡片角标（已通关 🏆 / 最高分）的数据源与性能 —— 2026-11-07
//
//  ★ 数据在哪：ProgressStore 把「每款最高分」「已通关列表」存在 AppStorage 的
//    **两个字符串**里（keys：`perGameBest` / `clearedGames`）。
//  ★ 为什么不能每张卡都调 ProgressStore.bestOf(id) / hasCleared(id)：
//      bestOf()    每次调用都 **JSON.parse 整个最高分字典**
//      hasCleared() 每次调用都 **split(',') 整个已通关串**
//    而列表要渲染 **355 张卡** ⇒ 每轮重建最多 355 次全量解析（平方级浪费）。
//  ★ 做法：按「原始串」做一层**静态缓存** —— 同一份串只解析一次，之后每张卡 O(1) 查表；
//    串变了（又玩了一局 / 新通关一款）才重解析一次，所有卡共享同一份。
//  ★ 全程**内存级**：AppStorage 本身就是内存 KV，这里不碰磁盘（落盘在 ProgressStore 里）。
//  ★ 不改成「父组件算好 Map 传进来」的原因：那要动 GamesTab（本轮写域只有本文件），
//    而且 @Prop Map 的比较/传递比字符串更绕；现在的方案是"只改一个文件就生效"。
//    代价：角标数据一变，355 张卡的 @StorageProp 都会被标记脏（Grid 虚拟化下实际只重建可见的几张）。
// ════════════════════════════════════════════════════════════════════════════
/**
 * 每款连胜（`ProgressStore.streaks` 里 `GameStreak` 的**最小投影**）。
 * ★ 为什么不直接 import `GameStreak`：它是 `ProgressStore.ets` 里**未导出**的 interface，
 *   而这里只需要三个字段 ⇒ 本地声明一份最小投影，结构兼容即可（`JSON.parse ... as` 断言）。
 */
interface StreakInfo {
  current: number;
  lastDay: string;      // YYYY-MM-DD
  solvedToday: boolean;
}

class CardBadgeCache {
  /** 上次解析用的原始串（哨兵值：保证首帧一定解析一次） */
  private static bestRaw: string = '@@init@@';
  private static bestMap: Map<string, number> = new Map<string, number>();
  private static clearedRaw: string = '@@init@@';
  private static clearedSet: Set<string> = new Set<string>();
  /** 每款通关次数（档位用）—— 与 best/cleared 同构：同一份串只解析一次 */
  private static clearsRaw: string = '@@init@@';
  private static clearsMap: Map<string, number> = new Map<string, number>();

  /** 最高分；0 = 没玩过 / 没有分 */
  static best(raw: string, id: string): number {
    if (raw !== CardBadgeCache.bestRaw) {
      CardBadgeCache.bestRaw = raw;
      CardBadgeCache.bestMap = new Map<string, number>();
      try {
        const m: Record<string, number> = JSON.parse(raw.length > 0 ? raw : '{}') as Record<string, number>;
        const keys: string[] = Object.keys(m);
        for (let i = 0; i < keys.length; i++) {
          CardBadgeCache.bestMap.set(keys[i], m[keys[i]]);
        }
      } catch (e) {
        // 坏数据 ⇒ 当空表：少一个角标，界面绝不崩（写成空 catch 有的 linter 会报"空块"）
        CardBadgeCache.bestMap = new Map<string, number>();
      }
    }
    const v: number | undefined = CardBadgeCache.bestMap.get(id);
    return v === undefined ? 0 : v;
  }

  /**
   * ★★★ 2026-11-08（成就 P2 · 方案 A）**每款徽章档位 0~4**
   *
   *   0 = 没通关（不画）；1 = 首通(≥1)；2 = 熟练(≥10)；3 = 精通(≥50)；4 = 大师(≥100)
   *   门槛与 `ProgressStore.TIER_NEED = [1,10,50,100]` **同口径**（那边是单一真相源；
   *   这里为了不把 ProgressStore 的整条依赖链拉进每个卡片，硬编码同一组数并靠注释对齐）。
   *   ⚠️ 解析走同一套"原始串变了才重解析"的缓存 ⇒ 355 张卡共享一次 `JSON.parse`。
   */
  static tier(raw: string, id: string): number {
    if (raw !== CardBadgeCache.clearsRaw) {
      CardBadgeCache.clearsRaw = raw;
      CardBadgeCache.clearsMap = new Map<string, number>();
      try {
        const m: Record<string, number> = JSON.parse(raw.length > 0 ? raw : '{}') as Record<string, number>;
        const keys: string[] = Object.keys(m);
        for (let i = 0; i < keys.length; i++) {
          CardBadgeCache.clearsMap.set(keys[i], m[keys[i]]);
        }
      } catch (e) {
        CardBadgeCache.clearsMap = new Map<string, number>();
      }
    }
    const n: number = CardBadgeCache.clearsMap.get(id) ?? 0;
    if (n >= 100) { return 4; }
    if (n >= 50) { return 3; }
    if (n >= 10) { return 2; }
    if (n >= 1) { return 1; }
    return 0;
  }

  /** 这款通关过吗 */
  static cleared(raw: string, id: string): boolean {
    if (raw !== CardBadgeCache.clearedRaw) {
      CardBadgeCache.clearedRaw = raw;
      CardBadgeCache.clearedSet = new Set<string>();
      if (raw.length > 0) {
        const parts: string[] = raw.split(',');
        for (let i = 0; i < parts.length; i++) {
          if (parts[i].length > 0) {
            CardBadgeCache.clearedSet.add(parts[i]);
          }
        }
      }
    }
    return CardBadgeCache.clearedSet.has(id);
  }

  // ───────── 每款连胜 / 今日已玩（2026-11-08 perf-hunter）─────────
  //  ★ 为什么要这层：这两个值原来是**父组件传的 `@Prop`**（`GamesTab` 在 ForEach 的
  //    itemGenerator 里现调 `ProgressStore.streakOf/playedToday`）。
  //    而 ForEach/LazyForEach **同 key 不重跑 itemGenerator** ⇒ 玩完一局回到首页，
  //    卡片上的 🔥「N 天」/「今日已玩」**不会刷新**（连切语言也救不回来：重渲染用的是那份拷贝）。
  //  ⇒ 改成卡片自己 `@StorageProp('streaks')` 订阅，和角标（`clearedGames`/`perGameBest`）**同构**；
  //    `ProgressStore.persistStreaks()` 现在每次连胜变化都会把整张表写进 AppStorage（那才是根因）。
  //  ⚠️ 与角标一样：同一份串只 `JSON.parse` 一次，355 张卡共享。
  private static streakRaw: string = '@@init@@';
  private static streakMap: Map<string, StreakInfo> = new Map<string, StreakInfo>();

  private static ensureStreaks(raw: string): void {
    if (raw === CardBadgeCache.streakRaw) {
      return;
    }
    CardBadgeCache.streakRaw = raw;
    CardBadgeCache.streakMap = new Map<string, StreakInfo>();
    try {
      const m: Record<string, StreakInfo> = JSON.parse(raw.length > 0 ? raw : '{}') as Record<string, StreakInfo>;
      const keys: string[] = Object.keys(m);
      for (let i = 0; i < keys.length; i++) {
        CardBadgeCache.streakMap.set(keys[i], m[keys[i]]);
      }
    } catch (e) {
      // 坏数据 ⇒ 当空表：少一个 🔥，界面绝不崩（同角标的处理）
      CardBadgeCache.streakMap = new Map<string, StreakInfo>();
    }
  }

  /** 这款当前连胜局数（0 = 没有 🔥） */
  static streak(raw: string, id: string): number {
    CardBadgeCache.ensureStreaks(raw);
    const s: StreakInfo | undefined = CardBadgeCache.streakMap.get(id);
    if (s === undefined) {
      return 0;
    }
    // ⚠️ 不写 `s.current === undefined`：ArkTS 严格模式下「number 与 undefined 比较」会报无用比较；
    //    这里用 `> 0` 兜住 undefined / NaN（两者 `> 0` 都是 false），行为等价且无类型告警。
    const v: number = s.current;
    return v > 0 ? v : 0;
  }

  /** 这款今天玩过没（口径与 `ProgressStore.playedToday` 一致：solvedToday && lastDay === 今天） */
  static playedToday(raw: string, id: string): boolean {
    CardBadgeCache.ensureStreaks(raw);
    const s: StreakInfo | undefined = CardBadgeCache.streakMap.get(id);
    if (s === undefined) {
      return false;
    }
    return s.solvedToday === true && s.lastDay === ProgressStore.today();
  }
}

/**
 * 最高分怎么显示（卡片上横向空间有限）
 *   1240 → `1,240` ｜ 1234567 → `1.2M`
 *   compact（窄卡片）→ `1.2k` ｜ `980`
 * ★ 只做"给人看"的千分位/缩写；数字本地化（阿拉伯-印度数字等）交给 Digits()，与全项目一致。
 */
/**
 * ★ 2026-11-10（判据：12 语言一视同仁）：`compact` 分支的 `k`/`M` 原本写死拉丁字母。
 *   在 zh/ja/ko/ru/ar 里，这与周围数字/文字不是一套 ⇒ 按语言给缩写，其余语言仍用 `k`/`M`。
 *   ⚠️ 不把 `M` 翻成「万」（`万` = 10^4，`M` = 10^6，量级不同）。
 */
function kUnit(): string {
  const l: string = I18n.current();
  if (l === 'zh' || l === 'ja') { return '千'; }
  if (l === 'ko') { return '천'; }
  if (l === 'ru') { return 'тыс.'; }
  if (l === 'ar') { return 'ألف'; }
  return 'k';
}

function mUnit(): string {
  const l: string = I18n.current();
  if (l === 'ru') { return 'млн'; }
  if (l === 'ar') { return 'مليون'; }
  return 'M';
}

function fmtBest(n: number, compact: boolean): string {
  const v: number = Math.floor(n);
  if (compact) {
    // ★ 窄卡片：省 2~3 个字符（角标区还要放 🏆 和 🔥，标题不能被挤没）
    if (v >= 1000) {
      return String(Math.round(v / 100) / 10) + kUnit();
    }
    return String(v);
  }
  if (v >= 1000000) {
    return String(Math.round(v / 100000) / 10) + mUnit();
  }
  const s: string = String(v);
  // ★★★ 2026-11-08：千分位分隔符要跟语言走。
  //   阿语的千分位是 `٬`（U+066C，ARABIC THOUSANDS SEPARATOR），不是拉丁逗号 ——
  //   原来写死 `','`，`Digits()` 只映射 0-9（标点原样透传）⇒ 阿语显示「١,٥١٠」
  //   混着拉丁逗号，和周围的阿拉伯数字不是一套。
  //   ⚠️ 为什么不用 toLocaleString：本项目的数字格式化全程自己控制（Digits/fmtBest），
  //      混入 Intl 会引入第二套规则；这里只换一个分隔符，最小改动。
  const sep: string = I18n.current() === 'ar' ? '٬' : ',';
  let out: string = '';
  let cnt: number = 0;
  for (let i = s.length - 1; i >= 0; i--) {
    out = s.charAt(i) + out;
    cnt++;
    if (cnt % 3 === 0 && i > 0) {
      out = sep + out;
    }
  }
  return out;
}

/** ───────────── 游戏卡 ───────────── */
@Component
export struct GameCard {
  /** 游戏图标位图（没有就退手柄） */
  private iconRes56(): Resource {
    const r = GameIcons.res(this.meta.id);
    return r !== undefined ? r : $r('app.media.ui_gamepad');
  }

  @Prop meta: GameMeta;
  // ★ 必须自己观察语言：ArkUI 只认 @State/@Prop/@StorageProp 的读取，
  //   光调 displayName()（读静态字段）不会让这张卡重渲染
  @StorageProp('lang') langCode: string = 'zh';
  /**
   * ★ 2026-10-13（P5 · 模拟器实测）：卡片自己**必须**观察 accent ——
   *   原来只调 `cardColorOf(meta)`：设置页改色后外层 GamesTab 会重绘，
   *   但 GameCard 的 `@Prop meta` 没变 ⇒ ArkUI 跳过这张卡的重建 ⇒
   *   59 款"跟随主题色"的卡片一直停在旧色（实测：点红后「宝石迷阵」仍是靛蓝 #6466F1）。
   */
  @StorageProp('accent') accentId: string = Palette.primary;
  /**
   * ★★★ 2026-10-16 实拍【德语 × 大字模式】抓到观感问题：
   *   大字模式下德语游戏名只剩 4 个字（「Bejeweled」→「Beje…」「Breakout」→「Bre…」）
   *   ★ 大字模式本来就是【给看不清的人用的】—— 名字只剩 4 个字 = 这模式失去意义
   *   ⇒ 修：大字模式允许【两行】显示名字；默认/简约仍一行 + 省略号
   *   ★ 必须自己观察 uiMode（ArkUI 只认 @State/@Prop/@StorageProp 的读取，同 lang/accent）
   */
  @StorageProp('uiMode') uiMode: string = 'normal';
  @Prop index: number = 0;
  @Prop theme: Theme = Theme.light();
  /**
   * ★★★ 2026-11-08 perf-hunter：**每款连胜 /「今日已玩」改为卡片自己订阅 AppStorage**
   *   原来这两个是父组件传的 `@Prop`（`GamesTab` 在 ForEach 的 itemGenerator 里现调
   *   `ProgressStore.streakOf/playedToday`）。而 **ForEach/LazyForEach 同 key 不重跑 itemGenerator**
   *   ⇒ 玩完一局回到首页，🔥「N 天」/「今日已玩」**不会刷新**；连切语言也救不回来
   *   （重渲染用的是 `@Prop` 那份**拷贝**，不会重新求值）。
   *   ⇒ 与角标（`clearedGames`/`perGameBest`，见下）**同构**：卡片自己 `@StorageProp` 订阅。
   *   配套改动：`ProgressStore.persistStreaks()` 现在每次连胜变化都会把整张表写进 `'streaks'`。
   *   ⚠️ 解析走 `CardBadgeCache`（同一份串只 parse 一次，355 张卡共享），别在 build 里直接 JSON.parse。
   */
  @StorageProp('streaks') streaksRaw: string = '{}';

  /** 这款当前连胜（0 = 没有 🔥）；读 @StorageProp 建立 ArkUI 依赖，解析走 CardBadgeCache */
  private streakNow(): number {
    if (!this.meta) {
      return 0;
    }
    const observed: string = this.streaksRaw;   // ← 依赖声明，别删
    return CardBadgeCache.streak(observed, this.meta.id);
  }

  /** 这款今天玩过没（口径同 `ProgressStore.playedToday`） */
  private playedTodayNow(): boolean {
    if (!this.meta) {
      return false;
    }
    const observed: string = this.streaksRaw;   // ← 依赖声明，别删
    return CardBadgeCache.playedToday(observed, this.meta.id);
  }
  /**
   * ★★★ 2026-11-07：**卡片角标（已通关 🏆 / 最高分）的数据源**。
   *
   * 为什么用 @StorageProp 而不是在 build() 里直接问 ProgressStore：
   *   · 值就在 AppStorage（**内存 KV**），读它不碰磁盘；
   *   · 值一变，这张卡**自动重建**（角标立刻刷新），不需要父组件逐个传参
   *     —— 本轮写域只有本文件，这样改一个文件就能生效；
   *   · 解析开销由上面的 CardBadgeCache 兜住（同一份串只 JSON.parse 一次，355 张卡共享）。
   * ⚠️ key 必须与 `ProgressStore.Keys.cleared` / `Keys.perGameBest` 的**字面量**一致；
   *    @StorageProp 的 key 只能写字面量，不能传常量。
   */
  @StorageProp('clearedGames') clearedRaw: string = '';
  @StorageProp('perGameBest') bestRaw: string = '{}';
  /**
   * ★★★ 2026-11-08（成就 P2 · 方案 A）：**每款通关次数** —— 角标小点的数据源。
   * 为什么用 @StorageProp 而不是在 build 里问 ProgressStore：
   *   `bumpClears()` 已经把整张表 `setOrCreate` 进 AppStorage ⇒ 通关一局，卡片**自动重建**
   *   （比 `tierOf()` 现算可靠：ForEach 同 key 不重跑 itemGenerator 的老坑，见上面 streaks 的注释）。
   * ⚠️ key 必须与 `ProgressStore.Keys.perGameClears` 的字面量一致（@StorageProp 只能写字面量）。
   */
  @StorageProp('perGameClears') clearsRaw: string = '{}';
  /**
   * 共享元素转场 id（动画 ①）—— 非空时这张卡参与 `geometryTransition` 补间。
   * 默认空串 = 不参与；GamesTab 只在"正在点开的那一张"上传入。
   */
  @Prop sharedId: string = '';
  onOpen: (id: string) => void = () => {};
  /** 长按 = 收藏 / 取消收藏 */
  onLongPress: (id: string) => void = () => {};
  // ★★★ 2026-10-30（PC / 2in1）：**右键菜单的两个回调**
  //   手机/平板没有右键 ⇒ 这两个回调永远不会被调用（零影响）。
  onMenu: (id: string, x: number, y: number) => void = () => {};
  /**
   * ★★★ 2026-10-30（PC / 2in1）：**方向键选游戏**
   *   卡片收到方向键时，把「往哪个方向走」交给父组件（GamesTab）决定。
   *   为什么不在卡片里做：网格列数、边界、当前筛选后的列表都在父组件手里。
   *   delta：-1 左 / +1 右 / -cols 上 / +cols 下
   */
  onArrow: (id: string, delta: number) => void = () => {};
  /** 是否允许右键菜单（只在桌面类为真 —— 见 Tv.on()） */
  @Prop allowMenu: boolean = false;
  /** 当前网格列数（方向键上下移动时要跳一整行）—— 由父组件现算传入 */
  /**
   * ★★★ 2026-11-01 真机（智慧屏 960×540）：**电视上打开应用，焦点不知道在哪**。
   *   全项目查过：只有 GameHost 一处 `.defaultFocus(...)`，首页列表**没有任何初始焦点**。
   *   ⇒ 方向键没有"当前焦点"可移动 ⇒ 按 DOWN/OK 什么也不发生。
   *   实测证据（960×540）：进首页 → DOWN ×2 → CENTER(2016)，
   *     元素列表完全没变；像素差分 bbox = (800,56)-(832,96)，
   *     **只有状态栏时钟跳了一分钟** —— 按键通道是通的（Back 键能返回），缺的是起点。
   *   ⇒ 首屏第一张卡 `defaultFocus(true)`，让焦点有个落点。
   *   ⚠️ 只在 Tv.on() 为真时才生效（手机/平板仍是 false，零回归）。
   */
  @Prop first: boolean = false;
  /**
   * ★★★ 2026-11-01 真机（智慧屏 960×540）：**`.focusBox(Tv.box())` 画不出来**。
   *   实测：方向键能精确移动焦点（0→4→8，与 cols=4 吻合）、CENTER 能进游戏，
   *   但截图上一个焦点框都没有 ⇒ **遥控器能用，用户却看不见焦点在哪**，
   *   这比"没实现"更糟（会以为遥控器坏了）。
   *   ⇒ 不依赖 focusBox 是否被渲染，自己用 `onFocus/onBlur` + 边框画一个。
   *     边框 4vp（3 米视距）、品牌主色、外扩 3vp（不压住卡片内容）。
   */
  @State focused: boolean = false;
  @Prop gridCols: number = 2;

  @State private pressed: boolean = false;
  /** ★ 2026-10-29（PC/2in1）：鼠标悬停态。只在桌面/大屏生效，手机零影响 */
  @State private hovered: boolean = false;
  // ★★★ 2026-10-14 奥森反馈「滑动时游戏还是闪现」⇒ 第三处根因修：
  //   原来是 `shown = false` ⇒ ArkUI 时序是【@State 初值(false) → aboutToAppear → build】
  //   ⇒ ★ 每张滚动中新建的卡片【第一帧就是 opacity 0 + 下移16】⇒ 然后才变可见 = 闪一下
  //   修法：初值改 true（★ 默认就是可见的）；只有【该做错峰进场的首屏卡片】
  //        才在 aboutToAppear 里先压成 false，再按 delay 亮起。
  @State private shown: boolean = true;
  // ★★★ 2026-10-14 闪现第 6 层：一次性进场闸门（GridItem 复用不许重播）
  private entered: boolean = false;

  aboutToAppear(): void {
    // ★★★ 2026-10-14 奥森反馈「主界面滑动时下面的游戏总是闪现出来」⇒ 修：
    //   根因：GamesTab 传的是 `i < 8 ? i : 8` ⇒ 第 9 张之后【全是 index=8】
    //        ⇒ 这里 enterDelay(8) = 320ms 延迟 ⇒ 配合 Grid 的 cachedCount(6)
    //           一边滚一边新建卡片 ⇒ ★ 每张新卡都 opacity 0 起步、320ms 后才淡入 = "闪现"
    //   修法：index < 0 ⇒ 首屏之外（滚动中才创建）⇒ ★ 直接显示，不做入场动画
    // index < 0 ⇒ 首屏之外（滚动中才创建）⇒ ★ 什么都不做，保持 shown=true ⇒ 立刻可见
    // ★★★★ 2026-10-14 闪现【第 6 层 · 真凶】（奥森第四次反馈「好像还是闪现」）：
    //   根因：`aboutToAppear` 在【GridItem 被复用/回收】时【也会重跑】——
    //        老代码每次都执行 `this.shown = false`，再等 `enterDelay(index)`（最多 320ms）才亮
    //        ⇒ 滚动中卡片会【先消失一瞬间再出现】= ★ 他看到的"闪现"
    //   （前 5 层修的都是"单张卡片的静态属性"，没查到"生命周期会重跑"这一层）
    //   ⇒ 修法：一次性闸门 —— 每个组件实例【只允许播一次】进场动画，复用一律跳过
    if (this.entered) {
      return;
    }
    this.entered = true;
    if (this.index < 0) {
      return;
    }
    // 首屏卡片：先压成不可见，再按错峰延迟亮起（这才是真正的"错峰进场"）
    this.shown = false;
    setTimeout(() => {
      this.shown = true;
    }, enterDelay(this.index));
  }

    /** 游戏名：中文语言用中文名，其余一律用国际通用英文名 */
  /** 副标题：中文语言用中文，其余一律用英文 */
  private taglineText(): string {
    const observed: string = this.langCode;   // ← 依赖声明，别删
    // ★ 2026-10-13 模拟器抓到：原来繁體直接返回 meta.tagline（简体）
    //   ⇒ 首页卡片在繁體下显示「宝石迷阵 / 交换消宝石」。displayTagline 内部对 zh-Hant 走 toTrad。
    return displayTagline(this.meta);
  }

  private gameTitle(): string {
    const observed: string = this.langCode;   // ← 依赖声明，别删
    return displayName(this.meta);
  }

  /** 卡片底色（★ 先读 accentId 建立依赖，否则改主题色这张卡不重建） */
  private cardColor(): string {
    const observed: string = this.accentId;   // ← 依赖声明，别删
    return cardColorOf(this.meta);
  }

  /** 整句模板（读语言字段建立 ArkUI 依赖）—— 例：tn('{n} 天', '{n} d', 3) */
  private tn(zh: string, en: string, n: number, f1?: string, f2?: string, f5?: string): string {
    const observed: string = this.langCode;   // ← 依赖声明，别删
    return TN(zh, en, n, f1, f2, f5);   // ★ 复数透传（不传则退回旧行为）
  }

  /** 图标资源（全部游戏各有各的位图）；表里没有就返回 undefined，退回 emoji */
  private iconRes(): Resource | undefined {
    return iconOf(this.meta.id);
  }

  // ───────── 角标（已通关 🏆 / 最高分）· 2026-11-07 ─────────

  /** 这款通关过吗（读 @StorageProp 建立 ArkUI 依赖；解析走 CardBadgeCache） */
  private isCleared(): boolean {
    if (!this.meta) {
      return false;
    }
    const observed: string = this.clearedRaw;   // ← 依赖声明，别删
    return CardBadgeCache.cleared(observed, this.meta.id);
  }

  /** 最高分（0 = 没玩过 / 没有分） */
  private bestScore(): number {
    if (!this.meta) {
      return 0;
    }
    const observed: string = this.bestRaw;      // ← 依赖声明，别删
    return CardBadgeCache.best(observed, this.meta.id);
  }

  /**
   * 最高分角标文字；'' = 不显示。
   * ★ 极小屏（tinyWatch 58vp 卡高 / tinyScreen）**不显示数字**：
   *   195vp 屏上卡片只有约 80vp 宽，底部角标区还要放 🔥 ⇒ 5 位数字塞不下。
   *   那时只留 🏆 —— "通关过"这个信息在极小屏上比"多少分"更重要（屏幕就这么大）。
   */
  private bestText(): string {
    if (Bp.tinyWatch() || Bp.tinyScreen()) {
      return '';
    }
    const n: number = this.bestScore();
    if (n <= 0) {
      return '';
    }
    // ★ 窄卡片（< 420vp）用缩写，否则 5 位数字会把标题挤掉
    return Digits(fmtBest(n, Bp.width < 420), this.langCode);
  }

  /** 🏆 / 档位点的显示条件（没通关就不画，省得 355 张卡里 340 张都有个空位） */
  private showCrown(): boolean {
    return this.isCleared();
  }

  /**
   * 档位点：`i` 是第几档（0~3）—— 已达成填实心，未达成留淡色。
   * 3vp 直径 = 胶囊里最小的可辨识尺寸（`FontSize.micro` 是 10，点直径取 0.3 倍）。
   */
  @Builder
  tierDot(i: number) {
    Row()
      .width(3).height(3)
      .borderRadius(1.5)
      .backgroundColor(this.tierNow() > i ? Overlay.onColor : Overlay.onColorFaint)
      .opacity(this.tierNow() > i ? 1 : 0.5)
  }

  /**
   * 这款练到第几档（0~4）。`tier >= 1 ⇔ 通关过` ——
   * 所以"档位点"在信息上**完全覆盖** 🏆（方案 A 敢直接替换它的依据）。
   */
  private tierNow(): number {
    if (!this.meta) {
      return 0;
    }
    const observed: string = this.clearsRaw;   // ← 依赖声明，别删
    return CardBadgeCache.tier(observed, this.meta.id);
  }

  /**
   * 底部角标占用的总宽度（vp）—— 文字的右内边距按它让位，
   * 否则副标题会被角标压住（判据 268 的老毛病；这次把新角标也一起算进去）。
   * ★ 无连胜时仍保留原来的 Space.xs（不无条件留空）。
   */
  private badgePadRight(): number {
    // ★ 2026-11-07 verifier-eng2 核算的配套条件①：**2 列手机卡（宽 <240）角标只留一个**
    //   ⇒ 否则 440 手机上三样全亮时副标题区只剩 26vp（真机截图：竖排 + 省略号）。
    //   窄卡上限 48（够放 🏆 + 一个分数或 🔥 N 天），宽卡仍按实际累加。
    // ★★★ 2026-11-07 **真机实测**（verifier-eng2 853×533，ratio 3.0）：
    //   三样全亮时胶囊实测 **94.3vp**，而上限 84 ⇒ 副标题可用宽只剩 25.3vp，
    //   「交换消宝石」被压到 **8vp 字号**（行盒 9.65 vs 正常 14.0 —— 这是铁证）。
    //   ⇒ **三样全亮时放弃分数**（只留 🏆 + 🔥 N 天）⇒ 胶囊 → ~64vp ⇒ 可用宽 25.3 → 44.9
    //      （另两样：只分数 26.0 / 只有🔥 41.0 都正常，所以只压缩三样全亮这一种）。
    const narrowCard: boolean = Bp.width < 480;
    // ★★★ 2026-11-30 竖屏 1080×2340 实测：窄屏分支原来**无条件返回 48**
    //   ⇒ 没有任何角标的卡也留 48vp，副标题只剩 ~2 字（「交换」/「消…」）。
    //   ⇒ 改为「先按真实角标算 p，再按屏宽封顶」：无角标 = Space.xs。
    let p: number = this.streakNow() > 0 ? 48 : Space.xs;
    if (this.showCrown()) {
      p += 18;
    }
    if (this.bestText().length > 0) {
      p += Bp.width < 420 ? 28 : 42;      // 窄卡片用缩写，占位也小
    }
    if (narrowCard) {
      return Math.min(p, 48);
    }
    if (this.showCrown() && this.bestText().length > 0 && this.streakNow() > 0) {
      // 三样全亮：角标只画 🏆 + 🔥（分数让位给副标题 —— 判据：可读文字 > 装饰数字）
      return 64;
    }
    // ★★★ 2026-11-07 奥森报「首页图标文字错位」——真机截图：「交换消宝石」被挤成竖排
    //   「交换」、「跳过吃子」→「跳过」。根因：三个角标全亮时 p 最大 = 48+18+42 = **108vp**，
    //   卡片副标题区只剩 ~30vp ⇒ 逐字换行成竖排。
    //   ⇒ 上限 **84vp**（verifier-eng2 按 FontSize.micro=10 逐项估：🏆11 + 分数24.5 + 🔥11 + 天数18
    //     + 间距9 + 内边距14 ≈ **87.5**，加右边距 6 ⇒ 至少要 84；72 会差 12–16vp）。
    return p > 84 ? 84 : p;
  }

  /**
   * ★ 2026-11-07 真机实测：**三样全亮时胶囊 94.3vp**，把副标题压到 25.3vp（「交换消宝石」只剩 8vp 字号）。
   *   ⇒ 三样全亮时不画分数（只留 🏆 + 🔥 N 天）⇒ 胶囊 → ~64vp。判据：可读文字 > 装饰数字。
   */
  private hasThreeBadges(): boolean {
    return this.showCrown() && this.streakNow() > 0 && this.bestText().length > 0;
  }

  /**
   * ★ 2026-11-07 判据 1782 的**公共净化函数**：剥掉译文**首尾**的装饰符号。
   *   为什么首尾都剥：`收起` 的箭头在尾部、`今日已打卡` 的 ✅ 在开头 —— 只剥一边救不了另一边。
   *   为什么集中在这一处：`StatsTab.stripArrow()` 和 `GamesTab.collapseLabel()` 是两份私有实现，
   *   都只剥 2~4 种字符、都不剥首字符 ⇒ 三处需求、三套代码、三倍漏改。
   */
  private stripEdgeMark(s: string): string {
    const marks: string = '✅⭕❌▲▼△▽ ';
    let t: string = s;
    while (t.length > 0 && marks.indexOf(t.charAt(0)) >= 0) {
      t = t.substring(1);
    }
    while (t.length > 0 && marks.indexOf(t.charAt(t.length - 1)) >= 0) {
      t = t.substring(0, t.length - 1);
    }
    return t;
  }

  /** 有没有任何底部角标要画 */  /** 有没有任何底部角标要画 */
  private hasBadge(): boolean {
    return this.showCrown() || this.bestText().length > 0 || this.streakNow() > 0;
  }

build() {
    // ★ P1「图标挤到一起」的根因（2026-10-13）：
    //   改前图标是 **Text(emoji)**，大小/基线/行高全由**系统 emoji 字体**决定 ——
    //   macOS 与鸿蒙用的不是同一套字体（Apple Color Emoji / Noto Color Emoji），
    //   同一个码位在两端量出来的行盒不一样 ⇒ 图标会顶到 52vp 盒子的边缘、
    //   视觉上就"贴着标题"。现在换成**固定尺寸的位图**，盒子与图像都由我们定死。
    Stack({ alignContent: Alignment.BottomEnd }) {
    Row({ space: 6 }) {
      // ── 左：图标（固定 48vp；今日已玩时右上角一枚 ✓）──
      // ★ 2026-10-29（六设备·运动手表 195vp 实测）：48vp 图标 + 标题在 139vp 宽的
      //   卡片里放不下 ⇒ 标题被截成「宝...」⇒ **极小屏（高 < 210vp）直接不画图标**，
      //   宽度全让给标题（标题字号已降为 sm、允许两行）。
      //   图标只是辅助识别，标题才是"这款叫什么"的答案。
      if (!Bp.tinyWatch()) {
        Stack({ alignContent: Alignment.TopEnd }) {
          if (this.iconRes() !== undefined) {
            // ★★★ 2026-11-07 奥森：「这些图标为什么间距这么大！图标可以都放到很大呀，
            //   直接有一些缝隙不就行了？」⇒ 图标 **40 → 56**（卡高 84 − 内 padding 10×2 = 64 可用），
            //   与文字间距 8 → 6。视觉上图标成了卡片的主角，缝隙只剩「挨着」。
            Image(this.iconRes())
              .width(56).height(56)
              .objectFit(ImageFit.Contain)
              .draggable(false)
              // ★★★ 2026-11-03（第 1023 轮）**图标与卡片"同色系"时边界像一条多余的线**
              //   奥森报「宝石迷阵图标上方两侧有黑边」，查到最后：
              //     · 355 个图标 PNG 几何完全一致，边缘亮度比中心还高（1.05）⇒ 素材里没有暗边
              //     · 真因：**Bejeweled 图标底色是紫色，与卡片紫色同色系**
              //       ⇒ 两者边界只差明度 ⇒ 看起来像"多出来的一条线"
              //     · 其它图标（粉/绿/橙）色相差得远 ⇒ 同样的边界被读成"图标框"，自然
              //   ⇒ 用**一层极淡的统一投影**把图标"托"起来，让每个图标都读成"浮在卡片上的物件"
              //     而不是"和卡片同色的一块补丁"。355 款一次性统一。
              .shadow({ radius: 4, color: '#26000000', offsetX: 0, offsetY: 1 })
          } else {
            // 兜底：资源表里没有这一款（理论上不会发生）⇒ 仍然画 emoji，别开天窗
            Image(this.iconRes56()).width(56).height(56).objectFit(ImageFit.Contain)
          }
          if (this.playedTodayNow()) {
            Text('✓')
              .accessibilityLevel('no')
              .fontSize(FontSize.micro)
              .fontColor(Accent.inkOn(Palette.emerald))
              .backgroundColor(Palette.emerald)
              .borderRadius(Radius.full)
              .width(16).height(16)
              .textAlign(TextAlign.Center)
          }
        }
        .width(56).height(56)
      }

      // ── 右：名称 + 副标题（与图标之间固定 Space.sm 间距，永不重叠）──
      Column({ space: Space.xs }) {
        Text(this.gameTitle())
          // ★ 2026-10-29（六设备·运动手表实测）：195vp 上标题被截成「宝...」
          //   ⇒ 极小屏（高 < 210vp）字号从 md 降到 sm、并允许两行，
          //     同时下面把 48vp 的图标藏起来，把宽度全让给标题。
          .fontSize(Bp.tinyWatch() ? FontSize.sm : FontSize.md)
          // ★★★ 2026-11-03（第 880 轮）**修一个从未生效的设计**：
          //   原来这里**连着两个 `.maxLines()`**：
          //     .maxLines(Bp.tinyWatch() ? 2 : 1)          ← 手表上允许两行
          //     .maxLines(this.uiMode === 'elder' ? 2 : 1)  ← **后写的覆盖了它**
          //   ⇒ ArkUI 里后写的属性覆盖前面的 ⇒ **"手表允许两行"从来没有生效过**，
          //     手表上一直按 `uiMode==='elder' ? 2 : 1` 走 ⇒ 只有 1 行
          //     （而 802-803 行的注释明确说"允许两行"，设计意图是相反的）。
          //   ⇒ 合并成一个条件：**任一条件成立就给两行**。
          .maxLines((Bp.tinyWatch() || this.uiMode === 'elder' || (this.gameTitle().length > 12 && !Bp.isWatch())) ? 2 : 1)
          .wordBreak(WordBreak.NORMAL)
          // ★★★ 2026-11-08（真机验收抓到的）：**俄语卡片标题被省略号截断**
          //   实测：「Составная …」「Непрерывн…」（4 列布局，每卡 ~500px 仍不够）
          //   修法选择：**先缩字号再省略**（与下一条副标题同一套机制），
          //     而不是"给俄语起个短名字" —— 理由：
          //       ① 语言中立：一次修好 ru/de/pt/it/fr 所有长名，不是只修眼前两个
          //       ② 游戏名是**专有名词**，缩写会失真（"Составная линия" ≠ "Составная"）
          //       ③ 隔壁副标题 20 行前就是这么做的（minFontSize(8)），概念一致、无新机制
          //       ④ 一行、可逆；真要再挤不下，下一步才是"宽屏改 3 列"（布局改动，另议）
          .minFontSize(8)
          .maxFontSize(Bp.tinyWatch() ? FontSize.sm : FontSize.md)
          .fontWeight(FontWeight.Bold)
          .fontColor(Accent.inkOn(this.cardColor()))
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')

        Text(this.taglineText())
          .fontSize(FontSize.xxs)
          // ★★★ 2026-10-14 奥森反馈「有些地方的文字显示明显不合适」（截图：2048 卡片副标题
          //   「合并数字，别把自己」被硬切）⇒ 根因：maxLines(1) 但【没设 textOverflow】
          //   ⇒ 超出部分直接【硬切】，连省略号都没有 ⇒ 看着像"文字坏了"。
          //   修法：① 自动缩小字号（minFontSize）⇒ 长副标题【尽量塞进一行】
          //        ② 真塞不下时用省略号（Ellipsis）⇒ 截断也体面 ✓
          .minFontSize(8)
          .maxFontSize(FontSize.xxs)
          // ★ 2026-10-19（对比度实测后改）：原来用 onColorSoft = 80% 白
          //   副标题在着色卡片上只有 2.51–3.16（最低的 lime 连 3.0 都不到）
          //   ⇒ 改纯白，3.09–4.10，+23%
          //   ⓘ 仍不到正文 4.5：那要把卡片从「实色底」改成「浅色底+深字」，属设计改动，留待真机看过
          .fontColor(Accent.inkOn(this.cardColor()))
          // ★★★ 2026-11-03（第 920 轮）**窄屏降级：副标题让位给徽章**
          //   440×744（真机实测）：「交换消宝石」+「🔥 1 天」**都完整、不重叠** ✅
          //   但 360vp 宽的手机（真实存在）上：
          //     文字区 = 82vp，「交换消宝石」需 48vp（minFontSize 8 时），
          //     徽章实测 **47vp** ⇒ 48 + 47 = **95vp > 82vp** ⇒ **物理放不下**。
          //   ⇒ 三档处理（判据 268）：
          //      宽 ≥ 420vp：副标题 + 徽章**都显示**（440 实测通过）
          //      宽 < 420vp：**有连胜时副标题不显示**（标题 + 徽章是更重要的信息）
          //      无连胜：副标题永远显示（没有徽章可让位）
          // ★★★ 2026-11-03（第 944 轮）**合并条件：两个 `.visibility` 后写覆盖前面的**
          //   第 920 轮为了"窄屏让位给徽章"写了 `(streak>0 && width<420) ? None : Visible`；
          //   第 942 轮为了"195 上隐藏副标题"又写了一个 `tinyWatch() ? None : Visible`
          //   ⇒ **后者无条件覆盖前者**（判据 162：同名属性后写生效）
          //      ⇒ 233 上 `tinyWatch()=false` ⇒ 返回 Visible ⇒ **副标题没隐藏**
          //      ⇒ 徽章「1 d」被压成 **3vp**（dump 实测）
          //   ⇒ 合并成一个条件：**任一情况成立就隐藏**。
          // ★★★ 2026-11-07 verifier-eng2 回归抓到：原条件 `hasBadge() && width<420`
          //   把「玩过就有最高分」也算进去 ⇒ **360–419vp 手机上几乎所有玩过的卡都没副标题**。
          //   ⇒ 只在「角标真的挤占超过 48vp」时才藏（判据 268 的本意）。
          .visibility(
            (Bp.tinyWatch() || (this.badgePadRight() > 48 && Bp.width < 420))
              ? Visibility.None : Visibility.Visible)
          // ★★★ 2026-11-03（第 932 轮）**英文 tagline 被截成「Bounce the ball, ...」**
          //   中文「一板一球，清空全场」9 字；英文 enTagline 是
          //   'Bounce the ball, clear every brick' **33 字符**（3.7 倍）
          //   ⇒ 卡片副标题区只有 84vp，即使 minFontSize 缩到 8vp 也放不下。
          //   ⇒ **允许 2 行**（信息完整 > 卡片紧凑；奥森要的是"显示全"，不是"省略号"）。
          //   ⚠️ 卡片高度同步 +17（见 GamesTab.cardH()），否则会溢出。
          // ★★★ 2026-11-07 奥森报「文字错位」：这里原来是 `maxLines(3)`
          //   ⇒ 副标题区被角标压到 ~30vp 时，**每个字占一行 ⇒ 竖排**（截图：「交换」「跳过」）。
          //   判据 932 的原话就是「允许 **2** 行」——3 行是我后来为英文长 tagline 加的，
          //   但代价是中文在窄区变竖排。**改回 2 行** + 省略号。
          // ★★★ 2026-11-07 verifier-eng2 量化：355 款 enTagline 中位 28 字符、>24 字符 **226 款**
          //   ⇒ 2 行时（三标签全亮只剩 ~58vp）226 款吃省略号；3 行时约 36 字符、只有 ~100 款。
          //   ⇒ **长 tagline 给 3 行，短的给 2 行**（中文 9 字仍 2 行，竖排不复发）。
          // ★ 2026-11-24：宽屏（≥700vp，横屏手机/平板）中文 tagline 只占一行就能放下，
          //   原来给它 2 行 ⇒ 末尾单字孤行（实测「一板一球，清空全场」第二行只有「场」）。窄屏仍 2 行。
          .maxLines(this.gameTitle().length > 12 ? 1 : (this.taglineText().length > 24 ? 3 : (((I18n.current() === 'zh' || I18n.current() === 'zh-Hant') && Bp.width >= 700) ? 1 : 2)))
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')
          // ★ 真机实测（2026-10-13 模拟器 1320px）：长副标题（「一板一球，清空全场」）
          //   会换行，第二行贴到卡片右缘 ⇒ 给文字块留出右边距
          // ★★★ 2026-11-03（第 920 轮）**奥森报"字显示不全"，修完宽度后暴露的新问题**：
          //   副标题「交换消宝石」被右下角的「🔥 1 天」连胜徽章压住了半个「石」字。
          //   根因：`Stack` 是 `BottomEnd`（徽章确实在右下角），而副标题
          //   `.width('100%')` 一直延伸到卡片右缘 ⇒ 与徽章重叠。
          //   改前只留 `Space.xs`(6vp)，而徽章实测宽约 **48vp**。
          //   ⇒ 有连胜时让出 48vp，没连胜时保持 6vp（不能无条件留空）。
          // ★ 2026-11-07：右内边距按**实际角标**算（🏆/分数/🔥 都算进去），
          //   不再写死"有连胜就 48" —— 否则新角标会压住副标题（判据 268 同类问题）。
          .padding({ end: LengthMetrics.vp(this.badgePadRight()) })
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      .justifyContent(FlexAlign.Center)
    }
    .width('100%')
    .alignItems(VerticalAlign.Center)
    // ★★★ 2026-11-03（第 919 轮）**奥森报「字没有显示全，变成……了」**
    //   真机 360×400 截图确认：卡片标题「宝石迷阵」被截成「宝石…」，
    //   副标题「一板一球，清空」被截成「一板一球，清…」。
    //   根因：卡片内横向空间被三样东西吃掉 ——
    //     图标 48 + 内 padding 32（16×2）+ Row 间距 10 = **90vp**
    //   而卡片总宽（2 列）只有约 152vp ⇒ **文字只剩 62vp**，
    //   但「宝石迷阵」4 字 × 16 = 64vp、「一板一球，清空」6 字 × 13 = 78vp。
    //   ⇒ 三处一起收：图标 48→**40**、内 padding 16→**10**、间距 10→**8**
    //     共省 **18vp** ⇒ 文字从 62 → **80vp** ⇒ 两种文字都放得下。
    //   ⚠️ 只在内 padding 上收，**外 margin 不动**（卡片之间的呼吸感不能动）。
    .padding(Space.sm)
    .backgroundColor(this.cardColor())
    .borderRadius(Radius.lg)
    // ★★★ 2026-11-04（第 1182 轮）：焦点描边画在**可见的胶囊**上（不是外层 Stack）
    //   ⇒ 与 backgroundColor/borderRadius 同层 ⇒ 描边形状与胶囊完全一致
    //   `Radius.lg` 必须与上一行的 borderRadius 相同（判据：描边圆角 = 元素圆角）
    .outline(Tv.focusOutline(this.focused && Tv.on(), Radius.lg))
    .shadow(Shadow.card)
    // ★ 动画 ①（2026-10-13）：与 GameHost 的整页容器配对做**跨页面**共享元素补间。
    //   ★ 用 `sharedTransition` 而不是 `geometryTransition`：
    //     d.ts（common.d.ts:20231）原文 —— "If the same id value is configured for a component
    //     on **the two pages**, this component is considered as a shared element of **the pages**"
    //     ⇒ 它**明确支持跨页面**；而 `geometryTransition` 的文档只讲"in and out components"（同页一对）。
    //   `Exchange` 是 d.ts 写的默认效果（位置/尺寸平滑交换），正合"卡片长大成整页"。
    .sharedTransition(this.sharedId, {
      // ★★★ 2026-10-14 奥森反馈「每个小游戏的开启动画非常诡异」⇒ 修：
      //   原来是 `Exchange`（位置/尺寸平滑交换）⇒ 卡片会长大成整页、内容被拉伸变形。
      //   但【目标组件是整页根容器】⇒ 整页内容都被从卡片尺寸"拽"到全屏
      //   ⇒ 文字横向拉扁、按钮压变形、emoji 缩放怪异；配上 Motion.slow 更明显。
      //   改为 `Static`：★ 元素只【平移】不改尺寸/外观 ⇒ 卡片滑到位即止，不再拉伸 ✓
      duration: Motion.base,
      // ⚠️ `curve` 的声明类型是 `Curve | string | ICurve`，但 ArkUI 的 DSL 属性**实际只吃 `Curve` 枚举**
      curve: Curve.Friction,
      type: SharedTransitionEffectType.Static
    })

      // ★ 连胜角标：叠在卡片右下角 —— 改前它占一行、把卡片撑高，
      //   同一行里"有连胜的卡"比"没连胜的卡"高出一截，网格参差不齐。
      //   叠上去之后卡片高度恒定，信息一点没少（奥森 2026-10-11 加的功能，不能丢）。
      // ★★★ 2026-11-07：底部角标**合并成一条**（🏆 已通关 → 最高分 → 🔥 连胜）。
      //   为什么合成一条而不各占一角：
      //     · 卡片只有四个角，右上角已被 ✓（今日已玩）用了 —— 再塞 🏆 会两个圆章叠一起；
      //     · 三样说的都是"这款的历史成绩"，放同一块底上读起来是一组信息；
      //     · 共用一个胶囊底 ⇒ 只有一行圆角、不会出现三个小胶囊互相挤。
      //   ⚠️ 顺序固定 🏆 → 分数 → 🔥：🔥 在最右，保持它原来"贴右下角"的位置不变。
      if (this.hasBadge()) {
        Row({ space: 3 }) {
          if (this.showCrown()) {
            if (Bp.tinyWatch()) {
              // ★ 极小屏（195vp / 58vp 卡高）：**保持 🏆**，不画点。
              //   理由：4 点占 16.5vp，而那个尺寸下胶囊还要塞 🔥 + 天数，会把标题挤没
              //   （见 `badgePadRight()` 里 2026-11-07 的真机实测）。
              Text('🏆').fontSize(FontSize.micro)
                .width(12).height(14).textAlign(TextAlign.Center)
                .accessibilityLevel('no')
            } else {
              // ★★★ 2026-11-08（成就 P2 · **方案 A：4 个档位点替换 🏆**）
              //   为什么敢替换：`tier >= 1 ⇔ 通关过` ⇒ 点和 🏆 是同一件事的两种画法，
              //   替换后信息**只增不减**（"通没通" → "练到第几档"）。
              //   宽度账：🏆 12vp → 4 点 16.5vp（点 3 + 间隔 1.5）⇒ **只 +4.5vp**，
              //   三样全亮时胶囊 64 → 68.5vp（`badgePadRight()` 给的 18 仍留了余量，不用改）。
              //   ⚠️ RTL：`.direction(Direction.Ltr)` 把顺序钉死成"少→多"。
              //     判据 1796（`direction` 能编译 ≠ 会生效）—— **阿语下必须真机看一眼**；
              //     万一不生效，点会从右往左长：对"进度感"来说其实**也不算错**（RTL 本就该从右起），
              //     但和设计稿不一致 ⇒ 那时退回"保持 🏆"。
              Row({ space: 1.5 }) {
                this.tierDot(0)
                this.tierDot(1)
                this.tierDot(2)
                this.tierDot(3)
              }
              .direction(Direction.Ltr)
              .height(14)
              .alignItems(VerticalAlign.Center)
              .accessibilityLevel('no')
            }
          }
          // ★★★ 2026-11-07 **真机实测**（verifier-eng2 853×533）：三样全亮时胶囊 **94.3vp**，
          //   把副标题压到 **25.3vp** ⇒「交换消宝石」被压到 **8vp 字号**（行盒 9.65 vs 正常 14.0）。
          //   ⇒ **三样全亮时不画分数**（只留 🏆 + 🔥 N 天）⇒ 胶囊 → ~64vp ⇒ 副标题可用宽 → 44.9。
          //   判据：**可读文字 > 装饰数字**。只有 🏆+分数、或只有分数+🔥 的组合不受影响。
          if (this.bestText().length > 0 && !this.hasThreeBadges()) {
            Text(this.bestText())
              .fontSize(FontSize.micro).fontColor(Accent.inkOn(this.cardColor())).fontWeight(FontWeight.Bold)
              .accessibilityLevel('no')
          }
          if (this.streakNow() > 0) {
            Text('🔥').fontSize(FontSize.micro)
              .width(12).height(14).textAlign(TextAlign.Center)
              .accessibilityLevel('no')
            Text(this.tn('{n} 天', '{n} d', this.streakNow(), '{n} день', '{n} дня', '{n} дней'))
              .fontSize(FontSize.micro).fontColor(Accent.inkOn(this.cardColor())).fontWeight(FontWeight.Bold)
          }
        }
        .padding({ left: 7, right: 7, top: Space.xxs, bottom: Space.xxs })
        .margin({ start: LengthMetrics.vp(0), end: LengthMetrics.vp(Space.xs), bottom: Space.xs })
        .backgroundColor(Overlay.chip)
        .borderRadius(Radius.full)
      }
    }
    .width('100%')
    // ★★★★ 2026-10-14 最终修（奥森给了决定性线索）：
    //   他说「成就页往下滑底下的成就就不会闪，是连贯出来的」
    //   ⇒ 对照发现：成就页的 GridItem **没有 .animation()**；游戏卡片有。
    //   ⇒ ★ 根因：`.animation()` 是【无条件绑定】的 —— 只要 GridItem 被新建/复用，
    //      ArkUI 就会对**前面整条链**做一次动画插值 ⇒ 卡片"动一下"= 闪。
    //      （与 shown 的值无关：前三次我改 index / cachedCount / shown 初值，都没碰到这条根因）
    //   ⇒ 修法：★ 去掉入场动画（opacity + translate），
    //      只保留【按下反馈】的 scale —— 与成就页保持一致 ⇒ 滚动时干净 ✓
    // ★★★★★ 2026-10-14 配合 GridItem 的 .height(232)：卡片【撑满】它
    //   ⇒ 每张卡等高 ⇒ 网格行位置可一次算出 ⇒ 滚动连贯（不再"跳着走"）
    .height('100%')
    // ★★★ 2026-11-01 删掉这一条 `.scale({ pressed ? Motion.pressScale : 1 })`：
    //   下面（约 922 行）已经有一个把 pressed / focused / hovered **三态合一**的 `.scale()`，
    //   而 ArkUI 里**后写的同名属性覆盖前面的** ⇒ 这一条是死代码，
    //   还容易让人误以为"按下用的是这里"。三态统一在下面维护。
    // ★★★★★ 2026-10-14 闪现【第 8 层 · 真凶】（奥森「上面没收起来时也会闪现」「大哥我求你了」）：
    //   根因：`.animation()` 会把【前面整条链】都纳入动画 —— ★ 包括 `.backgroundColor(this.cardColor())`！
    //        而 GridItem 被【回收换成另一个游戏】时，cardColor() 从旧色【插值渐变】到新色
    //        ⇒ 中间那些"发白/淡色"的帧 = ★ 他看到的"整个方块闪"
    //        （连拍 16 帧实拍：左 7 帧实色、右 8 帧全发白 ⇒ 铁证）
    //   ⇒ 修法：删掉无条件 .animation()，改用 animateTo 只作用于【按下反馈】那一个状态
    .onTouch((e: TouchEvent) => {
      if (e.type === TouchType.Down) {
        // ★ 按下反馈仍带动画，但【只动 pressed 这一个状态】⇒ 不会波及背景色
        animateTo({ duration: Motion.fast, curve: Motion.spring() }, () => {
          this.pressed = true;
        });
      } else if (e.type === TouchType.Up || e.type === TouchType.Cancel) {
        animateTo({ duration: Motion.fast, curve: Motion.spring() }, () => {
          this.pressed = false;
        });
      }
    })
    // ★★★ 2026-10-29（项目 F 阶段 2 · PC/2in1）：**鼠标悬停反馈**
    //   · 只在桌面/大屏上生效（`Bp.isDesktop() || Bp.isLg()`）⇒ 手机/平板上零影响
    //   · 悬停时：卡片轻微抬起（1 → 1.02）+ 阴影加深 + 描边高亮
    //   · 为什么要做：PC 上鼠标划过几百张卡，**没有任何反馈就不知道哪张能点**
    .onHover((isHover: boolean) => {
      if (!(Bp.isDesktop() || Bp.isLg())) {
        return;
      }
      animateTo({ duration: Motion.fast, curve: Motion.snap() }, () => {
        this.hovered = isHover;
      });
    })
    // ★★★★ 2026-11-01 奥森：「就算要有，不也应该和色块紧紧贴合吗？最好就没有」
    //   上一版焦点态用 `scale 1.04` —— **实测数据（y=405 逐卡量宽）**：
    //     卡1（焦点）宽 208.0vp ｜ 卡2 194.7 ｜ 卡3 194.3 ｜ 卡4 195.7
    //     间距：卡1→卡2 **6.0vp** ｜ 卡2→卡3 12.7 ｜ 卡3→卡4 13.0
    //   ⇒ 焦点卡被放大后**左右各外扩，把右侧间距从 13vp 压到 6vp** ——
    //     scale 不改变布局，但**视觉上会侵入间距**，读作"这一列挤了"。
    //   ⇒ **去掉焦点缩放**，焦点只靠光晕表达：
    //     卡片永远等大、间距永远均匀，这才是"紧紧贴合 / 最好没有"。
    //   （pressed / hovered 的缩放保留 —— 它们是**交互反馈**，不是"选中状态"，
    //     而且按下/悬停是瞬时的手感，间距不均看不见。）
    .scale({
      x: this.pressed ? Motion.pressScale : (this.hovered ? 1.02 : 1),
      y: this.pressed ? Motion.pressScale : (this.hovered ? 1.02 : 1)
    })
    // ★★★★ 2026-11-01 奥森问「宝石迷阵外面这层蓝框怎么回事」⇒ 迭代了三次：
    //
    //   第 1 版（他看到的）：`.border({ width: 4, color: Palette.primary })`
    //     ⇒ **#6366F1 靛蓝紫与紫卡撞色**，糊成"贴了一圈脏胶带"。
    //
    //   第 2 版：`.border({ width: 3, color: theme.ink })` + 主色外发光
    //     ⇒ 不撞色了，但**实心黑环很硬** —— 读作"被框住"，不是"被选中"。
    //
    //   第 3 版（当前）：**只留外发光 + 轻微放大，完全不要边框**
    //     · 焦点时 `scale 1.04` + 双层光晕（主色内晕 + 更大更淡的外晕）
    //     · 卡片"浮起来"是**最高级的选中语言**（macOS Dock / iOS 图标长按、
    //       Android 的 elevation、Material 的 selected state 都是这个路子）
    //     · `scale` 不影响布局（只改渲染）⇒ 卡片不会挤到邻居
    //     · hover 仍保留 2vp 墨边（鼠标悬停需要更"轻"的提示，且只有 PC 有）
    // ★★★ 2026-11-01 奥森：「就算要有，不也应该和色块紧紧贴合吗？最好就没有」
    //   ⇒ **不要边框**（这里原来是 hover 的 2vp 墨边，去掉）
    //   ⚠️ 同时修掉一个我自己引入的回归：下面原本又加了一个 `.scale()`，
    //      而 ArkUI 里**后写的 scale 覆盖前面的** ⇒
    //      上面那个 `pressed ? 0.97 : (hovered ? 1.02 : 1)` 会直接失效。
    //      ⇒ 合并成一个 scale，三个状态都要在里面。

    // ★★★ 2026-11-01 奥森：「所有图标的外面都有一层很淡的黑框…最好就没有」
    //   真相：那不是边框，是 `Shadow.card`（radius 16、8% 黑、offsetY 4）——
    //         **在卡片四周扩散出 16vp 的淡黑晕**，所以看着"不贴合"。
    //   修：
    //     · 焦点态：只留**主色光晕**（这是"选中"，不是"影子"）
    //     · 常态：**完全不要阴影** —— 卡片的层次靠色块自身的饱和度 + 白底的对比，
    //       这是奥森要的"紧紧贴合、最好没有"。
    // ★★★ 2026-11-03（第 1027 轮）**只在大屏/遥控器上显示焦点光晕**
//   奥森报「宝石迷阵图标外面像垫了张白纸，只有它有」——
//   查到最后：不是图标、不是卡片边框，是 **第一张卡自动获得了焦点**，
//   于是渲染 `radius 24 / #526366F1` 的主色光晕；
//   而 `#526366F1` 的 32% 靛蓝紫在**白底**上就是一圈**淡紫矩形轮廓**。
//   ⇒ 焦点光晕是给**遥控器/键盘**用的导航提示（TV、PC、2in1）；
//     手机/平板上**没有方向键**，自动聚焦第一张卡只是副作用 ⇒ **不该画出来**。
//   ⚠️ 不改 `focused` 状态本身（`onFocus/onBlur` 还管着别的逻辑），只改渲染条件。
      // ★★★ 2026-11-03（第 1159 轮）**修「能用但看不见」**（判据 493）
      //
      //   原条件：`this.focused && (Bp.isTv() || Bp.isDesktop())`
      //   而方向键能力条件是 `Tv.on() = Bp.isTv() || Bp.isDesktop() || **Bp.isLg()**`
      //   ⇒ **两者不一致**：在 `isLg`（平板横屏 / 智慧屏 960×540）上
      //      方向键能移焦点（`Tv.on()` 为真、`onKeyEvent` 生效），
      //      但光晕不画（此条件为假）⇒ **焦点在动，屏幕上什么都不变**
      //      ⇒ 用户会以为"方向键坏了"
      //
      //   ⇒ 改成**跟随能力开关** `Tv.on()`：
      //      方向键能用 ⇒ 焦点框就画；方向键不能用 ⇒ 不画（手机/手表上零回归）
      // ★★★ 2026-11-03（第 1164 轮）**删掉已证明不渲染的 `.shadow()`**（判据 492/495）
      //   第 1159 轮 A/B 对照（同一页面、同一焦点状态，只把条件置假）：
      //     卡片区像素差 **0** ⇒ `.shadow()` 在 `isLg` 上根本不渲染
      //   而第 1160 轮 A/B 证明 `.outline()` **渲染**（卡片区差 15,942 像素、紫圈肉眼可见）
      //   第 1162/1163 轮又在游戏内两支写法上各验一次
      //   ⇒ 这段 shadow 是**死代码**，留着只会让后来者以为"焦点框是它画的"（判据 494）
      // ★★★ 2026-11-03（第 1160 轮）**焦点框改用 `.outline()`**
      //   为什么加这条：第 1159 轮 A/B 对照证明 `.shadow()` 在 isLg 上**根本不渲染**
      //     （条件为真、日志显示 FOCUS 触发，但卡片区像素差 **0**）
      //   ⇒ 按判据 492/495，换一种"能证明会渲染"的手段：
      //     `.outline()` 是**外描边**，不覆盖 border、不参与布局
      //     4vp 实心主色环，在浅色卡片上对比度高、一眼可见
      //   ✅ 已 A/B 对照（第 1160 轮：卡片区 15,942 像素差）+ 游戏内两支写法（第 1162/1163 轮）
      //
      // ★★★ 2026-11-04（第 1182 轮）**把 `.outline()` 从这里的 Stack 移到了内层 Row**
      //   奥森报「宝石迷阵卡片旁边又有多余的东西了」⇒ 真因：
      //     · 这个 `Stack` 没有 `.height()`，被 `GridItem.height(cardH())` 撑到 **126vp**
      //     · 而可见的胶囊是内层 `Row`（有 backgroundColor + borderRadius），只有约 **61vp**
      //     · `Stack({ alignContent: BottomEnd })` 把 Row 压在底部 ⇒ 上半 65vp 是空的
      //   ⇒ 描边画在空 Stack 上 ⇒ **在胶囊上方多出一大块直角框**（截图实测）
      //   ⇒ 移到 Row 上，并传 `Radius.lg`（与胶囊的 borderRadius 一致）
    .animation({ duration: Motion.fast, curve: Motion.snap() })
    // ★★★ 2026-11-02（第 856 轮）：**读屏支持**。
    //   改前：卡片里的图标 / 标题 / 副标题 / ✓ 是四个独立文本节点，
    //        读屏会念成「💎 宝石迷阵 交换消宝石 ✓」——零散而且没有"这是一张可点的卡片"的信息。
    //   ⇒ `accessibilityGroup(true)` 把整张卡合成一个可访问对象，
    //     `accessibilityText` 给它一句完整的描述（名称 + 副标题 + 今日状态）。
    //   ⚠️ 游戏内棋盘格子**不做** a11y —— 那是视觉玩法，读屏无法等价替代（与色盲的边界同理）。
    .accessibilityGroup(true)
    // ★★★ 2026-11-03（第 1081 轮）**无障碍文本漏译**
    //   原代码把「，」和「，今日已玩」硬编码中文
    //   ⇒ 英文界面下，读屏（TalkBack / VoiceOver）会用**英文语音念中文** ⇒ 乱码
    //   ⇒ 对**盲人用户**是实打实的 bug（比视觉漏译更严重：他们别无选择）
    //   修：两处都走 L(zh, en)
    .accessibilityText(
      this.meta ? (displayName(this.meta) + L('，', ', ') + displayTagline(this.meta)
        + (this.playedTodayNow() ? L('，今日已玩', ', played today') : '')
        // ★ 2026-11-07：角标也要"读得出来" —— 读屏用户看不见 🏆 和数字。
        //   这里用 bestScore() 而不是 bestText()：极小屏上数字**不显示**，
        //   但读屏仍然该听到（信息不该因为屏幕小而消失）。
        + (this.showCrown() ? L('，已通关', ', cleared') : '')
        + (this.bestScore() > 0
          ? L('，最高分 ', ', best ') + Digits(fmtBest(this.bestScore(), false), this.langCode) : '')) : '')
    .onFocus(() => { this.focused = true; })
    .onBlur(() => { this.focused = false; })
    // ★★★ 2026-11-07 交互死角：**有 onFocus/onBlur 却没有 focusable** ⇒ 那两个回调
    //   一次都不会触发（死代码），而且电视/键盘**根本选不中这张卡**。
    //   它是主列表卡片，是全场最显眼的可点组件 —— 补上 focusable 让焦点真的进来，
    //   再补 onKeyEvent 让遥控器 OK 键等于点一下（与下面 onClick 同一动作）。
    .focusable(Tv.on())
    .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => {
      Haptics.tap();
      this.onOpen(this.meta.id);
    }); })
    .onClick(() => {
      Haptics.tap();
      this.onOpen(this.meta.id);
    })
    // ★★★ 2026-10-30（PC / 2in1）：**右键菜单**
    //   这是桌面端最自然的"更多操作"入口，等价于手机上的长按。
    //   用 `onMouse` 判 `MouseButton.Right` + `MouseAction.Press`
    //   （ArkUI 没有 `onRightClick`；`onMouse` 是官方给的路径）
    .onMouse((e: MouseEvent) => {
      if (!this.allowMenu) { return; }
      if (e.button === MouseButton.Right && e.action === MouseAction.Press) {
        Haptics.press();
        // 把点击位置传上去 —— 菜单要在鼠标处弹出，不是屏幕中央
        // ★★★ 2026-11-04（第 1204 轮）**修坐标空间用错**：
        //   `e.x` / `e.y` 的 SDK 定义是
        //     「X/Y coordinate of the mouse point in the **component coordinate system
        //       based on the event-responsive component**」
        //   ⇒ 是**相对被点卡片**的坐标（0..卡片宽/高），不是窗口坐标！
        //   而 `GamesTab` 的 `.position({x, y})` 需要的是**相对父容器**的坐标
        //   ⇒ 菜单会跑到屏幕上方（实测：y=118vp，而鼠标在 498..625vp 之间）
        //   ⇒ 改用 `e.windowX` / `e.windowY`（SDK：「coordinate system of the
        //     **current application window**」），与父容器（铺满窗口）一致
        this.onMenu(this.meta.id, e.windowX, e.windowY);
      }
    })
    .gesture(
      LongPressGesture({ repeat: false, duration: 250 })
        .onAction(() => {
          Haptics.press();
          this.onLongPress(this.meta.id);
        })
    )
    // ★★★ 2026-10-29（项目 F 阶段 2）：智慧屏焦点导航
    //   遥控器方向键在这里移动焦点，OK 键进游戏
    //   · Tv.on() 只在 Bp.isTv() 时为真 ⇒ 手机/平板/PC 上完全不起作用（零回归）
    //   · 焦点框由上面的 `.outline()` 画（第 1160 轮起）——
    //     原来这里还有 `.focusBox(Tv.box())`，但第 1159 轮 A/B 已证明它**从不渲染**
    //     （条件为真、FOCUS 日志触发，卡片区像素差 0）⇒ 第 1179 轮删掉（同上面对 `.shadow()` 的处理）
    // ★★★ 2026-10-30（PC / 2in1）：**稳定 id** —— 方向键导航靠它 requestFocus
    //   用 'card-' 前缀与 sharedId 的命名一致（共享元素补间也用这个前缀）
    .id('card-' + this.meta.id)
    .focusable(Tv.on())
    // ★ 首屏第一张卡默认拿焦点（仅 Tv.on() 时）—— 见 @Prop first 的注释
    .defaultFocus(this.first && Tv.on())
    // ★ 2026-11-04（第 1179 轮）：**删掉 `.focusBox(Tv.box())`**
    //   它是死代码：焦点框已由 L1054 的 `.outline()` 绘制。
    //   留着会让后来者以为"焦点框是它画的"（判据 494：效果必须能追到真正画它的那行）
    .onKeyEvent((e: KeyEvent) => {
      if (!Tv.on()) { return; }
      // ① 方向键：交给父组件的网格导航
      // ★★★ 2026-11-01 真机（智慧屏 960×540）**抓到一个从没生效过的注释**：
      //   原来的注释写「必须**吃掉**这个按键（返回 true），否则 ArkUI 的默认焦点遍历
      //   会同时把焦点挪到下一个可聚焦元素，和我们的网格导航打架」——
      //   **但 `onKeyEvent` 的回调签名是 `(e: KeyEvent) => void`，根本没法返回 true。**
      //   ⇒ 所以"吃掉"从未发生：走到列表边缘时（moveFocus 里 to 越界直接 return），
      //     按键没人消费 ⇒ ArkUI 默认遍历接手 ⇒ 焦点**溢出到下方页签**。
      //     实测表现：首页 DOWN×2 + RIGHT ⇒ **页面跳到「统计」页**（底部页签变蓝）。
      //   ⇒ 正确做法：`e.stopPropagation()` —— 这才是 ArkUI 里"吃掉按键"的 API。
      if (e.type === KeyType.Down && Tv.isArrow(e.keyCode)) {
        e.stopPropagation();
        const d: number = Tv.arrowDelta(e.keyCode, this.gridCols);
        if (d !== 0) { this.onArrow(this.meta.id, d); }
        return;
      }
      // ② 确认键：进游戏（同样 stopPropagation，避免默认行为叠加）
      if (Tv.handleKey(e, () => { this.onOpen(this.meta.id); })) {
        e.stopPropagation();
      }
    })
  }
}

/** ───────────── 分类筛选条 ───────────── */
@Component
export struct CategoryBar {
  /** ★★★ 2026-11-07 交互死角：智慧屏/键盘焦点环（分类 chip 需要） */
  @State private tvFocus: string = '';
  @StorageProp('lang') langCode: string = 'zh';
  /** ★ 2026-10-13（P5）：主题色观察源 —— 没它选中态不跟色 */
  @StorageProp('accent') accentId: string = Palette.primary;
  @Prop items: CatCount[] = [];
  @Prop selected: GameCategory = GameCategory.ALL;
  @Prop theme: Theme = Theme.light();
  onPick: (c: GameCategory) => void = () => {};

  /** 当前主题色（id 可能是 'system'，走 Accent 解析） */
  private accentColor(): string {
    const observed: string = this.accentId;
    return Accent.color(this.accentId);
  }

  /**
   * 分类名（★ 2026-10-13 模拟器抓到：原来 zh-Hant 直接返回 `it.cat`（简体枚举值）
   * ⇒ 首页筛选条在繁體下显示「经典 45 / 逻辑 44」。改成走 L()：简体原文、繁体转换、其它语言英文）
   */
  /** 分类图标（豆包 CLI 生成，深蓝灰底 + 白色线性，见 assets/gen-icons） */
  private catIcon(c: GameCategory): Resource {
    if (c === GameCategory.CLASSIC) { return $r('app.media.cat_classic'); }
    if (c === GameCategory.BOARD) { return $r('app.media.cat_board'); }
    if (c === GameCategory.LOGIC) { return $r('app.media.cat_logic'); }
    if (c === GameCategory.MATH) { return $r('app.media.cat_math'); }
    if (c === GameCategory.MEMORY) { return $r('app.media.cat_memory'); }
    if (c === GameCategory.WORD) { return $r('app.media.cat_word'); }
    if (c === GameCategory.SPATIAL) { return $r('app.media.cat_spatial'); }
    return $r('app.media.cat_all');
  }

  private catLabel(c: GameCategory): string {
    const observed: string = this.langCode;
    return L(c, catLabelEn(c));
  }

  /**
   * ★★★ 2026-11-02（第 894 轮）：分类条右端渐隐。
   *   问题：`scrollBar(BarState.Off)` 让用户看不出"还能往右滑"，
   *        首屏看到「空间」被切一半（853×533 横屏），以为坏了。
   *   做法：右端叠一条 12vp 的「页面底色渐隐」，沿 90° 从全透明过渡到不透明。
   *   ⚠️ **必须用 `overlay` 而不是包一层 Stack**：
   *      第一版写成 `Stack({ alignContent: End }) { Scroll(); Column().height('100%') }` ⇒
   *      那个 `height('100%')` 的兄弟把 Stack 撑满父容器，
   *      **把下面的分类胶囊整个挤出可见区，滚也滚不出来**（真机抓到）。
   *      `overlay` 不参与布局测量 ⇒ 零影响。
   *   ⚠️ 12vp < `.padding({ right: Space.lg })` 的 24vp
   *      ⇒ 即使滚到最右，最后一项也不会被遮住。
   */
  private fadeColor(): string {
    const b: string = this.theme.bg;          // 形如 #FAF8F3
    return b.length === 7 ? '#00' + b.substring(1) : b;
  }

  /** 分类胶囊左侧的小图标（@Builder：overlay 只接受 CustomBuilder） */
  @Builder
  catBadge(c: GameCategory) {
    Image(this.catIcon(c))
      .width(16).height(16)
      .borderRadius(8)
      .objectFit(ImageFit.Cover)
      .margin({ left: 8 })
      .hitTestBehavior(HitTestMode.None)
  }

  /** 右端渐隐层（@Builder 供 overlay 用，不参与布局） */
  @Builder
  fadeHint() {
    Column()
      .width(12)
      .height(28)                  // ★ 与分类胶囊同高（真机 bounds 82px ≈ 27vp），不是 '100%'
      .linearGradient({
        angle: 90,
        colors: [[this.fadeColor(), 0.0], [this.theme.bg, 1.0]]
      })
      .hitTestBehavior(HitTestMode.None)
      .accessibilityLevel('no')    // 纯装饰，读屏跳过
  }

  build() {
    Scroll() {
      Row({ space: Space.md }) {   // ★ 2026-10-13 奥森：「还是挤」⇒ 10vp → 16vp
        ForEach(this.items, (it: CatCount) => {
          // ★★★ 2026-10-16 实拍阿语抓到 BUG：it.count 是裸数字 ⇒
          //   阿拉伯语下分类胶囊显示【西文数字】，而同页计数行（走 Digits）是 ٠-٩ ⇒ 不一致
          //   ⇒ 修：套 Digits(..., this.langCode)（langCode 是 @StorageProp，换语言会重算）
          Text(this.catLabel(it.cat) + ' ' + Digits(String(it.count), this.langCode))
            .fontSize(FontSize.sm)
            .fontWeight(this.selected === it.cat ? FontWeight.Bold : FontWeight.Normal)
            .fontColor(this.selected === it.cat ? Accent.inkOn(this.accentColor()) : this.theme.inkSoft)
            .padding({ left: 30, right: Space.md, top: Space.xs, bottom: Space.xs })
            // ★ 2026-10-13 奥森：「间隔宽度应该比较统一」
            //   原来宽度随内容走（「经典 46」比「逻辑 44」宽）⇒ 看着不齐
            .constraintSize({ minWidth: 112 })
            .textAlign(TextAlign.Center)
            // ★ P1 残留（2026-10-13 奥森指出「按键连在一起」）：
            //   原来未选中用 `surface`（= 白），而页面底也是白 ⇒ **边界看不见** ⇒ 看着像连成一片。
            //   改成 `surfaceAlt`（浅灰）⇒ 边界立起来。
            .backgroundColor(this.selected === it.cat ? this.accentColor() : this.theme.surfaceAlt)
            // ★ 再加一道 1px 描边：`surfaceAlt`(#FCFBF4) 和页面底太接近，
            //   光靠底色仍看不出边界 ⇒ 描边是让"每个键各是各的"最直接的手段
            .border({
              width: 1,
              color: this.selected === it.cat ? this.accentColor() : this.theme.line
            })
            .borderRadius(Radius.full)
            .animation({ duration: Motion.fast, curve: Motion.spring() })
            .focusable(Tv.on())
            .onFocus(() => { this.tvFocus = 'CT1722'; })
            .onBlur(() => { if (this.tvFocus === 'CT1722') { this.tvFocus = ''; } })
            .outline(Tv.focusOutline(this.tvFocus === 'CT1722', Radius.full))
            .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => {
                            Haptics.tap();   // ★ 2026-10-19 按压反馈
              this.onPick(it.cat);
            
            }); })
            // ★ 2026-11-08 读屏：合并整行为一个可访问对象并念出内容
            .accessibilityGroup(true)
            .accessibilityText(this.catLabel(it.cat) + ' ' + Digits(String(it.count), this.langCode))
            .accessibilityLevel('yes')
            .overlay(this.catBadge(it.cat), { align: Alignment.Start })
            .onClick(() => {
              Haptics.tap();   // ★ 2026-10-19 按压反馈
              this.onPick(it.cat);
            })
        }, (it: CatCount) => it.cat)
      }
      .padding({ left: Space.lg, right: Space.lg })
    }
    .scrollable(ScrollDirection.Horizontal)
    .scrollBar(BarState.Off)
    .width('100%')
    // ── 右端渐隐（12vp）：内容在这里"淡出屏幕"，暗示还能往右滑 ──
    .overlay(this.fadeHint(), { align: Alignment.End })
    // ★ 2026-10-13 奥森：「两个蓝色按钮连在一起，中间都没有白色间隔」
    //   根因：父 Column 没有 space，两个 chip 行上下紧贴 ⇒ 给分类条自己加上下边距
    .margin({ top: Space.lg, bottom: Space.xs })   // ★ 奥森要求「隔开一定距离」⇒ 10vp → 20vp
  }
}

