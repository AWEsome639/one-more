/**
 * 游戏宿主页 —— 顶栏 + 游戏区 + 结算弹窗
 *
 * ⚠️ 本文件的「导入区」与「分发链」由 tools/gen_dispatcher.py 自动生成，
 *    加游戏只需在 games/ 下新建文件（含 `gameId: 'xxx'`），然后跑：
 *        python3 tools/gen_dispatcher.py && bash build.sh
 *
 * 契约（GAME_BRIEF.md）：
 *   @Prop theme: Theme
 *   @Prop @Watch('onRestart') restartToken: number
 *   onFinish: (r: GameResult) => void
 */

import { LengthMetrics } from '@kit.ArkUI';
import { GameIcons } from '../core/GameIcons';
import { promptAction } from '@kit.ArkUI';
import { TG } from '../core/GameI18n'
import { TN } from '../core/I18n';
import { Commentary, CommResult } from '../core/Commentary';
import { Skin } from '../core/Skin';
import { Hint } from '../ai/Hint';
import { Demo } from '../core/Demo';
import { Tv } from '../core/Tv';
import { Bp } from '../core/Bp';
import { Sound } from '../core/Sound';
import { router } from '@kit.ArkUI';
import { window } from '@kit.ArkUI';
import { FontSize, Space, Radius, Palette, Motion, Theme, Shadow, Layout, Accent, Cell } from '../core/Design';
import { IconPress, RollingNumber } from '../core/MotionKit';
import { GAMES, findGame, GameMeta, GameResult, difficultyFactor, displayTagline, displayName } from '../core/GameRegistry';
import { ProgressStore } from '../core/ProgressStore';
// ★★★ 2026-10-23 路线 E：每局结束记一条游玩记录
import { GameLog, PlayRecord } from '../core/GameLog';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { Haptics } from '../core/Haptics';
import { Back } from '../core/Back';
import { SparkBurst } from '../components/SparkBurst';
import { CandleChart } from '../components/CandleChart';
import { GameDiff } from '../core/GameDiff';
import { AppClock } from '../core/AppClock';
import { ViewTune } from '../core/ViewTune';
import { I18n, L, Digits } from '../core/I18n';
import { WatchGames } from '../core/WatchGames';
// ── 游戏实现（自动生成，勿手改）──
import { G2048 } from '../games/G2048';
import { GAbReversalOddball } from '../games/GAbReversalOddball';
import { GActionSequenceRecall } from '../games/GActionSequenceRecall';
import { GAffixFactory } from '../games/GAffixFactory';
import { GAkari } from '../games/GAkari';
import { GAlgebraicBalance } from '../games/GAlgebraicBalance';
import { GAlgebraicInequalitySolver } from '../games/GAlgebraicInequalitySolver';
import { GAlphabetSudoku } from '../games/GAlphabetSudoku';
import { GAnagramDefinition } from '../games/GAnagramDefinition';
import { GAngleFinder } from '../games/GAngleFinder';
import { GAreaPerimeterMatch } from '../games/GAreaPerimeterMatch';
import { GArithmeticChain } from '../games/GArithmeticChain';
import { GAssociativePairs } from '../games/GAssociativePairs';
import { GAttentionalBlink } from '../games/GAttentionalBlink';
import { GAttentionalBlinkProbe } from '../games/GAttentionalBlinkProbe';
import { GBalanceScale } from '../games/GBalanceScale';
import { GBaseConversionRun } from '../games/GBaseConversionRun';
import { GBaseShift } from '../games/GBaseShift';
import { GBejeweled } from '../games/GBejeweled';
import { GBinaryCode } from '../games/GBinaryCode';
import { GBinaryMatrixRank } from '../games/GBinaryMatrixRank';
import { GBinaryMatrixRankAll } from '../games/GBinaryMatrixRankAll';
import { GBinaryPuzzle } from '../games/GBinaryPuzzle';
import { GBinaryScaleBalance } from '../games/GBinaryScaleBalance';
import { GBinomialMatch } from '../games/GBinomialMatch';
import { GBlinkDetector } from '../games/GBlinkDetector';
import { GBlockCount3d } from '../games/GBlockCount3d';
import { GBlockEscape } from '../games/GBlockEscape';
import { GBlockStackingPhysics } from '../games/GBlockStackingPhysics';
import { GBoxCompletion } from '../games/GBoxCompletion';
import { GBreakout } from '../games/GBreakout';
import { GBridges } from '../games/GBridges';
import { GBridgesAll } from '../games/GBridgesAll';
import { GBubbleShooter } from '../games/GBubbleShooter';
import { GCalculationSprint } from '../games/GCalculationSprint';
import { GCardCountingMemory } from '../games/GCardCountingMemory';
import { GCategoryFluency } from '../games/GCategoryFluency';
import { GChainReaction } from '../games/GChainReaction';
import { GChalkAndTalk } from '../games/GChalkAndTalk';
import { GChangeBlindness } from '../games/GChangeBlindness';
import { GShogi } from '../games/GShogi';
import { GChineseCheckers } from '../games/GChineseCheckers';
import { GJungqi } from '../games/GJunqi';
import { GJunqi4 } from '../games/GJunqi4';
import { GOneMoreRun } from '../games/GOneMoreRun';
import { GOneLine } from '../games/GOneLine';
import { GTidalFour } from '../games/GTidalFour';
import { GMorris } from '../games/GMorris';
import { GBanqi } from '../games/GBanqi';
import { GPentago } from '../games/GPentago';
import { GCurbKiss } from '../games/GCurbKiss';
import { GTheGreen } from '../games/GTheGreen';
import { GMuster } from '../games/GMuster';
import { GHaul } from '../games/GHaul';
import { GTripod } from '../games/GTripod';
import { GDotsBoxes } from '../games/GDotsBoxes';
import { GQuoridor } from '../games/GQuoridor';
import { GQuarto } from '../games/GQuarto';
import { GUltimateTTT } from '../games/GUltimateTTT';
import { GSim } from '../games/GSim';
import { GOrderChaos } from '../games/GOrderChaos';
import { GNineHoles } from '../games/GNineHoles';
import { GHex } from '../games/GHex';
import { GBackgammon } from '../games/GBackgammon';
import { GBattleship } from '../games/GBattleship';
import { GYavalath } from '../games/GYavalath';
import { GSantorini } from '../games/GSantorini';
import { GOware } from '../games/GOware';
import { GAlquerque } from '../games/GAlquerque';
import { GYGame } from '../games/GYGame';
import { GBlackjack } from '../games/GBlackjack';
import { GVideoPoker } from '../games/GVideoPoker';
import { GDominoes } from '../games/GDominoes';
import { GDraughts } from '../games/GDraughts';
import { GJungle } from '../games/GJungle';
import { GThreeKingdoms } from '../games/GThreeKingdoms';
import { GChess } from '../games/GChess';
import { GCheckers } from '../games/GCheckers';
import { GChimpTest } from '../games/GChimpTest';
import { GChoiceReactionTime } from '../games/GChoiceReactionTime';
import { GCircuitConnect } from '../games/GCircuitConnect';
import { GClassicMaze } from '../games/GClassicMaze';
import { GCognateCatch } from '../games/GCognateCatch';
import { GCollatz } from '../games/GCollatz';
import { GColorFlood } from '../games/GColorFlood';
import { GColorMatch } from '../games/GColorMatch';
import { GColorMazeNav } from '../games/GColorMazeNav';
import { GColorWordMatchUp } from '../games/GColorWordMatchUp';
import { GCommonDenominator } from '../games/GCommonDenominator';
import { GCompassMaze } from '../games/GCompassMaze';
import { GComplexFoldingNets } from '../games/GComplexFoldingNets';
import { GCompoundConnect } from '../games/GCompoundConnect';
import { GConjunctionSearch } from '../games/GConjunctionSearch';
import { GConnectFour } from '../games/GConnectFour';
import { GConsonantReconstruct } from '../games/GConsonantReconstruct';
import { GContextClues } from '../games/GContextClues';
import { GContinuousPairedAssociate } from '../games/GContinuousPairedAssociate';
import { GContinuousRecognition } from '../games/GContinuousRecognition';
import { GConundrumAnagram } from '../games/GConundrumAnagram';
import { GCorsiBackwardSpan } from '../games/GCorsiBackwardSpan';
import { GCorsiBlocks } from '../games/GCorsiBlocks';
import { GCountdownMath } from '../games/GCountdownMath';
import { GCountingSheep } from '../games/GCountingSheep';
import { GCountingSpan } from '../games/GCountingSpan';
import { GCrossSectionSlice } from '../games/GCrossSectionSlice';
import { GCrossword } from '../games/GCrossword';
import { GCrown } from '../games/GCrown';
import { GCryptoArithmetic } from '../games/GCryptoArithmetic';
import { GCryptogram } from '../games/GCryptogram';
import { GCryptogramAll } from '../games/GCryptogramAll';
import { GCubeNetFold } from '../games/GCubeNetFold';
import { GD2Attention } from '../games/GD2Attention';
import { GDefinitionDash } from '../games/GDefinitionDash';
import { GDelayedMatchSample } from '../games/GDelayedMatchSample';
import { GDigitSpanReverse } from '../games/GDigitSpanReverse';
import { GDigitSwapEq } from '../games/GDigitSwapEq';
import { GDirectionsRecall } from '../games/GDirectionsRecall';
import { GDistractorMatrix } from '../games/GDistractorMatrix';
import { GDividedAttention } from '../games/GDividedAttention';
import { GDivisibilityDash } from '../games/GDivisibilityDash';
import { GDnms } from '../games/GDnms';
import { GDominosa } from '../games/GDominosa';
import { GDoodleJump } from '../games/GDoodleJump';
import { GDoubleNBack } from '../games/GDoubleNBack';
import { GDoubleTrouble } from '../games/GDoubleTrouble';
import { GDualCoding } from '../games/GDualCoding';
import { GDualMirror } from '../games/GDualMirror';
import { GDualTaskMemory } from '../games/GDualTaskMemory';
import { GDynamicSalience } from '../games/GDynamicSalience';
import { GEinsteinRiddle } from '../games/GEinsteinRiddle';
import { GEtymologyOrigin } from '../games/GEtymologyOrigin';
import { GEtymonOddball } from '../games/GEtymonOddball';
import { GEventTimelineMemory } from '../games/GEventTimelineMemory';
import { GExponentTower } from '../games/GExponentTower';
import { GFaceNameAssociation } from '../games/GFaceNameAssociation';
import { GFaceTraitAssociation } from '../games/GFaceTraitAssociation';
import { GFactBinder } from '../games/GFactBinder';
import { GFactorFinder } from '../games/GFactorFinder';
import { GFeatureMatrixRecall } from '../games/GFeatureMatrixRecall';
import { GFeatureMatrixRecallAll } from '../games/GFeatureMatrixRecallAll';
import { GFibonacciMerge } from '../games/GFibonacciMerge';
import { GFillomino } from '../games/GFillomino';
import { GFindWord } from '../games/GFindWord';
import { GFlankerTest } from '../games/GFlankerTest';
import { GFlappy } from '../games/GFlappy';
import { GFocusTunnel } from '../games/GFocusTunnel';
import { GFractionMatch } from '../games/GFractionMatch';
import { GFractionMatcher } from '../games/GFractionMatcher';
import { GFractionalPizza } from '../games/GFractionalPizza';
import { GFreecell } from '../games/GFreecell';
import { GFrequencyTap } from '../games/GFrequencyTap';
import { GFutoshiki } from '../games/GFutoshiki';
import { GGame24 } from '../games/GGame24';
import { GGearRotation } from '../games/GGearRotation';
import { GGearTrainDirection } from '../games/GGearTrainDirection';
import { GGeometricVision } from '../games/GGeometricVision';
import { GGhostTap } from '../games/GGhostTap';
import { GGo9 } from '../games/GGo9';
import { GGoNoGo } from '../games/GGoNoGo';
import { GGokigenNaname } from '../games/GGokigenNaname';
import { GXiangqi } from '../games/GXiangqi';
import { GLudo } from '../games/GLudo';
import { GGomoku } from '../games/GGomoku';
import { GGrammarPolice } from '../games/GGrammarPolice';
import { GGrammarSort } from '../games/GGrammarSort';
import { GGraphCoordinatePlot } from '../games/GGraphCoordinatePlot';
import { GGravitySort } from '../games/GGravitySort';
import { GGridDisplacement } from '../games/GGridDisplacement';
import { GGroceryList } from '../games/GGroceryList';
import { GHanoi } from '../games/GHanoi';
import { GHeyawake } from '../games/GHeyawake';
import { GHitori } from '../games/GHitori';
import { GHitoriAll } from '../games/GHitoriAll';
import { GHomophoneHunt } from '../games/GHomophoneHunt';
import { GHueSort } from '../games/GHueSort';
import { GInequalityBalanceOps } from '../games/GInequalityBalanceOps';
import { GInequalityDash } from '../games/GInequalityDash';
import { GInterlockPuzzle } from '../games/GInterlockPuzzle';
import { GKakurasuSums } from '../games/GKakurasuSums';
import { GKakuro } from '../games/GKakuro';
import { GKakuroMini } from '../games/GKakuroMini';
import { GKenken } from '../games/GKenken';
import { GKlotski } from '../games/GKlotski';
import { GKurodoko } from '../games/GKurodoko';
import { GLaserLink } from '../games/GLaserLink';
import { GLaserReflect } from '../games/GLaserReflect';
import { GLetterBridge } from '../games/GLetterBridge';
import { GLetterCancellation } from '../games/GLetterCancellation';
import { GLetterFrequencyScan } from '../games/GLetterFrequencyScan';
import { GLetterGridSwapper } from '../games/GLetterGridSwapper';
import { GLifeGame } from '../games/GLifeGame';
import { GLighthouses } from '../games/GLighthouses';
import { GLightsOut } from '../games/GLightsOut';
import { GHearts } from '../games/GHearts';
import { GKayles } from '../games/GKayles';
import { GChopsticks } from '../games/GChopsticks';
import { GTreblecross } from '../games/GTreblecross';
import { GGrundy } from '../games/GGrundy';
import { GPig } from '../games/GPig';
import { GPente } from '../games/GPente';
import { GPataxx } from '../games/GPataxx';
import { GPGobblet } from '../games/GPGobblet';
import { GLiarsDice } from '../games/GLiarsDice';
import { GYote } from '../games/GYote';
import { GTriad } from '../games/GTriad';
import { GHidato } from '../games/GHidato';
import { GBaghChal } from '../games/GBaghChal';
import { GSurakarta } from '../games/GSurakarta';
import { GDara } from '../games/GDara';
import { GDobutsu } from '../games/GDobutsu';
import { GFanorona } from '../games/GFanorona';
import { GOnitama } from '../games/GOnitama';
import { GCribbage } from '../games/GCribbage';
import { GLinesOfAction } from '../games/GLinesOfAction';
import { GLightTrails } from '../games/GLightTrails';
import { GShobu } from '../games/GShobu';
import { GTchoukaillon } from '../games/GTchoukaillon';
import { GCanStop } from '../games/GCanStop';
import { GUr } from '../games/GUr';
import { GPyramid } from '../games/GPyramid';
import { GGinRummy } from '../games/GGinRummy';
import { GPylos } from '../games/GPylos';
import { GKamisado } from '../games/GKamisado';
import { GHive } from '../games/GHive';
import { GDurak } from '../games/GDurak';
import { GDvon } from '../games/GDvon';
import { GLunar } from '../games/GLunar';
import { GConnect6 } from '../games/GConnect6';
import { GSeega } from '../games/GSeega';
import { GCheat } from '../games/GCheat';
import { GLockPattern } from '../games/GLockPattern';
import { GLogicalSyllogisms } from '../games/GLogicalSyllogisms';
import { GMagicSquares } from '../games/GMagicSquares';
import { GMagnets } from '../games/GMagnets';
import { GMahjongSolitaire } from '../games/GMahjongSolitaire';
import { GMancala } from '../games/GMancala';
import { GMandalaRecall } from '../games/GMandalaRecall';
import { GMandelbrot } from '../games/GMandelbrot';
import { GMastermind } from '../games/GMastermind';
import { GMasyu } from '../games/GMasyu';
import { GMatch3 } from '../games/GMatch3';
import { GMathGuess } from '../games/GMathGuess';
import { GMathMaze } from '../games/GMathMaze';
import { GMathPath } from '../games/GMathPath';
import { GMatrixMultiplier } from '../games/GMatrixMultiplier';
import { GMatrixMultiplierMatch } from '../games/GMatrixMultiplierMatch';
import { GMatrixReasoning } from '../games/GMatrixReasoning';
import { GMazeNav3d } from '../games/GMazeNav3d';
import { GMemory } from '../games/GMemory';
import { GMemoryMatrix } from '../games/GMemoryMatrix';
import { GMemoryPalace } from '../games/GMemoryPalace';
import { GMentalAbacus } from '../games/GMentalAbacus';
import { GMentalCalendar } from '../games/GMentalCalendar';
import { GMentalMapping } from '../games/GMentalMapping';
import { GMentalRotation } from '../games/GMentalRotation';
import { GMinesweeper } from '../games/GMinesweeper';
import { GMirrorImage } from '../games/GMirrorImage';
import { GMirrorMaze } from '../games/GMirrorMaze';
import { GMirrorTracing } from '../games/GMirrorTracing';
import { GMissingOperator } from '../games/GMissingOperator';
import { GMissingVowels } from '../games/GMissingVowels';
import { GModularClockArithmetic } from '../games/GModularClockArithmetic';
import { GModuloClock } from '../games/GModuloClock';
import { GModuloPath } from '../games/GModuloPath';
import { GMultiTrackCounter } from '../games/GMultiTrackCounter';
import { GMultipleObjectTracking } from '../games/GMultipleObjectTracking';
import { GNBack } from '../games/GNBack';
import { GNarrativeRecall } from '../games/GNarrativeRecall';
import { GNavonHierarchical } from '../games/GNavonHierarchical';
import { GNegativeSpaceDetection } from '../games/GNegativeSpaceDetection';
import { GNim } from '../games/GNim';
import { GNonogram } from '../games/GNonogram';
import { GNoriNori } from '../games/GNoriNori';
import { GNumberBonds } from '../games/GNumberBonds';
import { GNumberBondsAll } from '../games/GNumberBondsAll';
import { GNumericalEstimation } from '../games/GNumericalEstimation';
import { GNurikabe } from '../games/GNurikabe';
import { GObjectDisplacement } from '../games/GObjectDisplacement';
import { GObjectShuffle } from '../games/GObjectShuffle';
import { GOddEvenFlash } from '../games/GOddEvenFlash';
import { GOddOneOut } from '../games/GOddOneOut';
import { GOddRotation } from '../games/GOddRotation';
import { GOneLetterShift } from '../games/GOneLetterShift';
import { GOperationSpan } from '../games/GOperationSpan';
import { GOrbitTap } from '../games/GOrbitTap';
import { GOxymoronHunt } from '../games/GOxymoronHunt';
import { GPalindromeBuilder } from '../games/GPalindromeBuilder';
import { GPangramSprint } from '../games/GPangramSprint';
import { GPaperFolding } from '../games/GPaperFolding';
import { GPathFinder } from '../games/GPathFinder';
import { GPathIntersect } from '../games/GPathIntersect';
import { GPathRecall } from '../games/GPathRecall';
import { GPatternSequenceDraw } from '../games/GPatternSequenceDraw';
import { GPegSolitaire } from '../games/GPegSolitaire';
import { GAmazons } from '../games/GAmazons';
import { GBreakthrough } from '../games/GBreakthrough';
import { GKonane } from '../games/GKonane';
import { GTafl } from '../games/GTafl';
import { GBeatTrack } from '../games/GBeatTrack';
import { GKalah } from '../games/GKalah';
import { GAbalone } from '../games/GAbalone';
import { GDomineering } from '../games/GDomineering';
import { GChomp } from '../games/GChomp';
import { GYahtzee } from '../games/GYahtzee';
import { GCrazyEights } from '../games/GCrazyEights';
import { GGoFish } from '../games/GGoFish';
import { GOldMaid } from '../games/GOldMaid';
import { GFarkle } from '../games/GFarkle';
import { GToadFrog } from '../games/GToadFrog';
import { GShutBox } from '../games/GShutBox';
import { GThirty } from '../games/GThirty';
import { GRps } from '../games/GRps';
import { GBulls } from '../games/GBulls';
import { GLemon } from '../games/GLemon';
import { GWhac } from '../games/GWhac';
import { GSlingshot } from '../games/GSlingshot';
import { GKnight } from '../games/GKnight';
import { GNQueens } from '../games/GNQueens';
import { GMonty } from '../games/GMonty';
import { GKnightsKnaves } from '../games/GKnightsKnaves';
import { GWythoff } from '../games/GWythoff';
import { GEuclid } from '../games/GEuclid';
import { GGoofspiel } from '../games/GGoofspiel';
import { GPercentagePeak } from '../games/GPercentagePeak';
import { GPercentageShopping } from '../games/GPercentageShopping';
import { GPeripheralFocus } from '../games/GPeripheralFocus';
import { GPerspectiveShiftView } from '../games/GPerspectiveShiftView';
import { GPerspectiveTaking } from '../games/GPerspectiveTaking';
import { GPhoneticGuess } from '../games/GPhoneticGuess';
import { GPipes } from '../games/GPipes';
import { GPixelMimic } from '../games/GPixelMimic';
import { GPolyominoTiling } from '../games/GPolyominoTiling';
import { GPong } from '../games/GPong';
import { GPortmanteauSplit } from '../games/GPortmanteauSplit';
import { GPosnerSpatialCueing } from '../games/GPosnerSpatialCueing';
import { GPrimeFactorTrees } from '../games/GPrimeFactorTrees';
import { GPrimeGapHunt } from '../games/GPrimeGapHunt';
import { GPrimeHunter } from '../games/GPrimeHunter';
import { GProbeDigitSpan } from '../games/GProbeDigitSpan';
import { GPythagoreanTripleBuilder } from '../games/GPythagoreanTripleBuilder';
import { GQuickMath } from '../games/GQuickMath';
import { GRadicalRoots } from '../games/GRadicalRoots';
import { GReadingSpan } from '../games/GReadingSpan';
import { GReflexTap } from '../games/GReflexTap';
import { GRelationalMemory } from '../games/GRelationalMemory';
import { GReverseStroop } from '../games/GReverseStroop';
import { GReversi } from '../games/GReversi';
import { GRhymeMaster } from '../games/GRhymeMaster';
import { GRhythmMaster } from '../games/GRhythmMaster';
import { GRomanArithmetic } from '../games/GRomanArithmetic';
import { GRoomInspector } from '../games/GRoomInspector';
import { GRotatingMaze } from '../games/GRotatingMaze';
import { GRuleSwitcher } from '../games/GRuleSwitcher';
import { GRunningMemorySpan } from '../games/GRunningMemorySpan';
import { GSchulte } from '../games/GSchulte';
import { GSdmt } from '../games/GSdmt';
import { GSemanticAssociation } from '../games/GSemanticAssociation';
import { GSemanticDistance } from '../games/GSemanticDistance';
import { GSemanticLink } from '../games/GSemanticLink';
import { GSentenceUnscramble } from '../games/GSentenceUnscramble';
import { GSequenceSleuth } from '../games/GSequenceSleuth';
import { GSequenceStack } from '../games/GSequenceStack';
import { GSetTheoryVenn } from '../games/GSetTheoryVenn';
import { GShadowPivot } from '../games/GShadowPivot';
import { GShapeShifter } from '../games/GShapeShifter';
import { GShellGame } from '../games/GShellGame';
import { GShikaku } from '../games/GShikaku';
import { GSieveVisualizer } from '../games/GSieveVisualizer';
import { GSilentLetterSearch } from '../games/GSilentLetterSearch';
import { GSilhouetteMatch } from '../games/GSilhouetteMatch';
import { GSilhouetteMatchOrtho } from '../games/GSilhouetteMatchOrtho';
import { GSimonCommand } from '../games/GSimonCommand';
import { GSimonSays } from '../games/GSimonSays';
import { GSimonSequence } from '../games/GSimonSequence';
import { GSkyscrapers } from '../games/GSkyscrapers';
import { GSlide15 } from '../games/GSlide15';
import { GSlidePuzzle } from '../games/GSlidePuzzle';
import { GSlitherlink } from '../games/GSlitherlink';
import { GSnake } from '../games/GSnake';
import { GSnake3D } from '../games/GSnake3D';
import { GSokoban } from '../games/GSokoban';
import { GSolitaire } from '../games/GSolitaire';
import { GSopt } from '../games/GSopt';
import { GSortingVisualizer } from '../games/GSortingVisualizer';
import { GSourceMonitoring } from '../games/GSourceMonitoring';
import { GSpatialCabinetMemory } from '../games/GSpatialCabinetMemory';
import { GSpatialConflict } from '../games/GSpatialConflict';
import { GSpellingSprint } from '../games/GSpellingSprint';
import { GSpiderSolitaire } from '../games/GSpiderSolitaire';
import { GSpoonerismSolver } from '../games/GSpoonerismSolver';
import { GSpotlightTrack } from '../games/GSpotlightTrack';
import { GStaircaseMemory } from '../games/GStaircaseMemory';
import { GSternbergTask } from '../games/GSternbergTask';
import { GStopSignal } from '../games/GStopSignal';
import { GStoryBuilder } from '../games/GStoryBuilder';
import { GStroopNumberSize } from '../games/GStroopNumberSize';
import { GStroopTest } from '../games/GStroopTest';
import { GSubitizingRush } from '../games/GSubitizingRush';
import { GSudoku } from '../games/GSudoku';
import { GSudokuHex } from '../games/GSudokuHex';
import { GSumPyramid } from '../games/GSumPyramid';
import { GSumSnake } from '../games/GSumSnake';
import { GSwitchTask } from '../games/GSwitchTask';
import { GSyllableStack } from '../games/GSyllableStack';
import { GSymbolDigitAssoc } from '../games/GSymbolDigitAssoc';
import { GSymbolLogic } from '../games/GSymbolLogic';
import { GSymbolicFlanker } from '../games/GSymbolicFlanker';
import { GSymmetry } from '../games/GSymmetry';
import { GSymmetrySpan } from '../games/GSymmetrySpan';
import { GTangleFix } from '../games/GTangleFix';
import { GTangram } from '../games/GTangram';
import { GTapa } from '../games/GTapa';
import { GTarget10 } from '../games/GTarget10';
import { GTargetNumber } from '../games/GTargetNumber';
import { GTaskSwitching } from '../games/GTaskSwitching';
import { GTemporalOrder } from '../games/GTemporalOrder';
import { GTemporalOrderJudgment } from '../games/GTemporalOrderJudgment';
import { GTennerGrid } from '../games/GTennerGrid';
import { GTentsAndTrees } from '../games/GTentsAndTrees';
import { GTetris } from '../games/GTetris';
import { GTicTacToe } from '../games/GTicTacToe';
import { GTopology } from '../games/GTopology';
import { GTowerOfHanoi } from '../games/GTowerOfHanoi';
import { GTowerOfLondon } from '../games/GTowerOfLondon';
import { GTracePath } from '../games/GTracePath';
import { GTrailMaking } from '../games/GTrailMaking';
import { GTripleSequence } from '../games/GTripleSequence';
import { GTripletsLogic } from '../games/GTripletsLogic';
import { GTypingSpeed } from '../games/GTypingSpeed';
import { GTypoglycemiaDecoder } from '../games/GTypoglycemiaDecoder';
import { GUnitConverterPro } from '../games/GUnitConverterPro';
import { GVectorDotProduct } from '../games/GVectorDotProduct';
import { GVectorGridAlignment } from '../games/GVectorGridAlignment';
import { GVektorVector } from '../games/GVektorVector';
import { GVennNumbers } from '../games/GVennNumbers';
import { GVerbalAnalogies } from '../games/GVerbalAnalogies';
import { GVigilanceTask } from '../games/GVigilanceTask';
import { GVisualCrowdingAcuity } from '../games/GVisualCrowdingAcuity';
import { GVisualSearch } from '../games/GVisualSearch';
import { GVisualSearchAll } from '../games/GVisualSearchAll';
import { GVisualSearchConjunction } from '../games/GVisualSearchConjunction';
import { GVisualStatisticalLearning } from '../games/GVisualStatisticalLearning';
import { GVocabularyBuilder } from '../games/GVocabularyBuilder';
import { GVowelReconstruct } from '../games/GVowelReconstruct';
import { GWaterSort } from '../games/GWaterSort';
import { GWireframe3dRotation } from '../games/GWireframe3dRotation';
import { GWisconsinCardSorting } from '../games/GWisconsinCardSorting';
import { GWordAssociationRecall } from '../games/GWordAssociationRecall';
import { GWordGridConnection } from '../games/GWordGridConnection';
import { GWordLadder } from '../games/GWordLadder';
import { GWordLadderStep } from '../games/GWordLadderStep';
import { GWordMastermind } from '../games/GWordMastermind';
import { GWordPairAssociateMemory } from '../games/GWordPairAssociateMemory';
import { GWordScramble } from '../games/GWordScramble';
import { GWordSearch } from '../games/GWordSearch';
import { GWordSnakeTrail } from '../games/GWordSnakeTrail';
import { GWordSurge } from '../games/GWordSurge';
import { GWordWheel } from '../games/GWordWheel';
import { GWordle } from '../games/GWordle';
import { GYajilin } from '../games/GYajilin';
import { LanMatch } from '../core/LanMatch';
import { LanRace } from '../core/LanRace';

@Entry
@Component
struct GameHost {

  /** 难度标签（读 diffTick 建立 ArkUI 依赖） */
  private diffLabel(): string {
    const tick: number = this.diffTick;
    const raw: number = GameDiff.rawOf(this.gameId);
    const forced: string = GameDiff.forced();
    const d: number = GameDiff.of(this.gameId);
    // RC610：调试强制档生效时，页头必须显示游戏实际使用的档；只有未强制时才显示"自动·实际档"。
    if (forced.length > 0) {
      return this.t(ProgressStore.DIFF_NAME[d][0], ProgressStore.DIFF_NAME[d][1]);
    }
    // ★★★ 2026-10-23 路线 F：自动档要让人**看见它现在调到了哪一档**
    //   只显示"自动"的话，玩家不知道里面在做什么 ⇒ 显示「自动·困难」
    if (raw === 3) {
      const real: number = GameDiff.of(this.gameId);
      const autoCn: string = TG('自动');
      const realCn: string = this.t(ProgressStore.DIFF_NAME[real][0], ProgressStore.DIFF_NAME[real][1]);
      return autoCn + '·' + realCn;
    }
    // ★★★ 2026-10-16 实拍日语发现：原来非中文一律用【英文】难度名 ⇒ 日语玩家看到 "Normal"
    //   ⇒ 改走 this.t(cn, en)：EXTRA 里有 12 语言的难度名（简单/普通/困难）
    const cn: string = ProgressStore.DIFF_NAME[d][0];
    const en: string = ProgressStore.DIFF_NAME[d][1];
    return this.t(cn, en);
  }

  /** 难度对应的颜色：简单绿 / 普通蓝 / 困难橙 */
  private diffColor(): string {
    const raw: number = GameDiff.rawOf(this.gameId);
    const d: number = GameDiff.of(this.gameId);
    // RC610：颜色同样跟随实际生效档；强制档生效时不再沿用玩家原选择的颜色。
    if (GameDiff.forced().length > 0) {
      if (d === 0) {
        return Palette.emerald;
      }
      if (d === 2) {
        return Palette.orange;
      }
      return this.accentColor();
    }
    // ★ 路线 F：自动档用紫色 —— 它是个"模式"不是"档位"，颜色也要能分辨
    if (raw === 3) {
      return Palette.violet;
    }
    if (raw === 0) {
      return Palette.emerald;
    }
    if (raw === 2) {
      return Palette.orange;
    }
    return this.accentColor();
  }

  /** 取当前语言的文案（必须读 langCode 建立 ArkUI 依赖，否则不重渲染） */
  /** 副标题：窄屏只取逗号前的核心短语（避免「合并数字…」被省略号截断） */
  /** 窄屏 + 长名：标题允许两行、副标题让位（否则只剩 "Conti…" / "Remem…"） */
  private narrowLongTitle(): boolean {
    if (!(Bp.width > 0 && Bp.width < 420)) {
      return false;
    }
    const n: string = this.meta ? displayName(this.meta) : '';
    if (n.length > 12) {
      return true;
    }
    // RC732~RC742：日语「マスターマインド」「シャット・ザ・ボックス」「ブラックジャック」「ビデオポーカー」「モンティ・ホール」「グーフシュピール」「ゴーフィッシュ」等短码点但全角长标题未达长度门槛；单行缩字后仍被省略号截断。
    // 仅对 Mastermind / ShutBox / Blackjack / VideoPoker / MontyHall / Goofspiel / GoFish 按全角视觉宽度判断（半角1、全角2），超过12才走既有的小字号两行分支；
    // 不缩短官方译名，也不改其他游戏或其他语言的标题判据。
    // 两侧加括号：避免被 check_lan_lobby_sync 的 `this.gameId === '<id>') {` 正则误当成真正的组件挂载分支。
    if ((this.gameId === 'mastermind') || (this.gameId === 'shutbox') || (this.gameId === 'blackjack') || (this.gameId === 'video_poker') || (this.gameId === 'monty_hall') || (this.gameId === 'goofspiel') || (this.gameId === 'go_fish')) {
      let units: number = 0;
      for (let i = 0; i < n.length; i++) {
        units += (n.charCodeAt(i) >= 0x2E80 ? 2 : 1);
      }
      return units > 12;
    }
    return false;
  }

  /** RC682：实测该360vp手机tinyScreen也为真；窄屏长标题无论tiny判定如何统一12fp两行，普通标题仍原单行/字号。 */
  private longTitleTwoLine(): boolean {
    return this.narrowLongTitle();
  }

  private subTagline(): string {
    let s: string = this.meta ? displayTagline(this.meta) : '';
    if (Bp.width > 0 && Bp.width < 420) {
      const cut: number = s.indexOf('，');
      const cut2: number = s.indexOf(', ');
      if (cut > 0) {
        s = s.substring(0, cut);
      } else if (cut2 > 0) {
        s = s.substring(0, cut2);
      }
    }
    return s;
  }

  private t(zh: string, en: string): string {
    const observed: string = this.langCode;
    // ★ 2026-10-13（P4）：这里原来是中英二元式 `observed === 'en' ? en : zh` ——
    //   日/韩/西/法/德/葡/俄/意/阿 十种语言全退中文，繁体也被吞。必须走 L()（12 语言 + 简繁转换）。
    return L(zh, en);
  }
  @StorageProp('lang') langCode: string = 'zh';

  /**
   * ★ 2026-11-08 RTL 判据 —— `const observed` 是**渲染依赖声明，别删**。
   *   为什么不用裸 `I18n.isRTL()`：`I18n.current()` 返回 `I18n.cached` 静态字段，
   *   ArkUI 看不到依赖 ⇒ 切语言后箭头/方向不会重算。摸一下 @StorageProp 才有依赖。
   *   （同类坑见 Common.ets 的 taglineText()/gameTitle()）
   */
  private rtl(): boolean {
    const observed: string = this.langCode;   // ← 依赖声明，别删
    return I18n.isRTL();
  }
  /** ★ 2026-10-13（P5）：主题色观察源 —— 设置页改色，本页立刻跟 */
  @StorageProp('accent') accentId: string = Palette.primary;
  /** 当前主题色（id 可能是 'system'，一律走 Accent 解析） */
  private accentColor(): string {
    const observed: string = this.accentId;
    return Accent.color(this.accentId);
  }

  @State meta: GameMeta | undefined = undefined;
  /** ★ 动画 ① 共享元素转场 id（与首页那张卡同名；空串 = 不参与） */
  @State private sharedId: string = '';
  @State gameId: string = '';
  /** 观战模式（只读；不结算、不记成就） */
  @State watchMode: boolean = false;
  /** 投票暂停：当前是否处于暂停（双方一致） */
  @State pauseOn: boolean = false;
  @State nonce: number = 0;
  // ★ 难度标签必须读一个 @State —— 只调 ProgressStore.diffOf() 的话
  //   ArkUI 看不到依赖，切了难度标签不会重渲染（同一个坑踩了四次）
  @State diffTick: number = 0;
  // ★★★ 2026-10-19 真机抓到：原来这里是 `@State dark`（写死 false、从不更新）
  //   ⇒ 深色模式下，别的页面（主页/统计/设置/局域网页）都是深色，
  //     唯独【游戏页】和【结算弹窗】一直是浅色 —— 用户会看到"点进去突然变白"
  //   ⇒ 改成与其余 5 个页面一致的写法：订阅 AppStorage 里的 themeDark
  //     （StatsTab / SettingsTab / GamesTab / LanLobby / Index 都是这么写的）
  @StorageProp('themeDark') dark: boolean = false;
  @State showResult: boolean = false;
  @State aiComment: string = '';
  @State lastGain: number = 0;
  /** ★ 本局新解锁的成就（结算面板要展示并庆祝） */
  @State newAch: string[] = [];
  /** RC813：这款游戏最近 ≤7 局得分（旧→新）—— 结算弹窗蜡烛走势；空 = 不画 */
  @State private histVals: number[] = [];
  /** RC823：结算弹窗「最近 7 局」蜡烛可点选（-1 = 未选）；histDates 与 histVals 平行记录每局结束时间 */
  @State private histPick: number = -1;
  private histDates: number[] = [];

  /** 成就 id → 本地化名称（此前结算里直接显示 first_play 这种内部 id） */
  private achTitle(id: string): string {
    const all: string[][] = ProgressStore.achievementList();
    for (let i = 0; i < all.length; i++) {
      if (all[i][0] === id) { return this.t(all[i][2], all[i][4]); }
    }
    return id;
  }

  /** 成就点评：按类别给一句，不联网、可复算 */
  private achComment(id: string): string {
    if (id.indexOf('streak') >= 0 || id.indexOf('days') >= 0) {
      return this.t('连着来的日子，有重量', 'Showing up again — that weighs something');
    }
    if (id.indexOf('level') >= 0) {
      return this.t('等级只是刻度，手感才是真的', 'Levels are just marks; the feel is what counts');
    }
    if (id.indexOf('hour') >= 0) {
      return this.t('时间花在了会回响的地方', 'Time spent where it echoes');
    }
    if (id.indexOf('solve') >= 0 || id.indexOf('clear') >= 0) {
      return this.t('这一局，干净利落', 'Clean finish, no loose ends');
    }
    if (id.indexOf('kind') >= 0 || id.indexOf('play') >= 0) {
      return this.t('你把「玩」慢慢变成了习惯', 'Play is turning into a habit');
    }
    return this.t('值得记一笔', 'Worth a note');
  }

  /**
   * ★★★ 2026-11-05（第 1393 轮）**本局用过几次提示**
   *
   *   判据 1314/1315/1321：审计发现提示**完全免费**，而部分提示**直接给答案**，
   *   且「完美主义 💎」原来只看得分 ⇒ 点提示也能拿。
   *   现已由 `HintCost` + `ProgressStore.finishGame` 修正，
   *   而**成本必须让玩家看见**（判据 1324：在结算时说，不打断操作）。
   */
  @State lastHintsUsed: number = 0;
  /** ★ 滚动计数用（0 → 最终值）：直接内联 Text 读它，才能逐帧刷新 */
  @State gainShown: number = 0;
  @State scoreShown: number = 0;
  /** 数字滚动器（原来是 countTimer 手写的那套，2026-10-13 提取成公共件） */
  private roll: RollingNumber = new RollingNumber();
  @State lastScore: number = 0;
  @State lastMs: number = 0;
  @State lastSolved: boolean = false;
  /**
   * ★★★ 2026-10-23 路线 E：进游戏页的时间戳与本局是否已结算
   *
   * 为什么需要：原来【中途退出一个字都不记】——
   *   GameHost 没有 onBackPress，aboutToDisappear 也不调 finishGame
   *   ⇒ 玩家玩一半退出，数据层完全看不到这件事
   *   ⇒ 而「放弃点」恰恰是路线 F（难度自适应）最有用的信号：
   *      在哪一关放弃的、放弃了多久之后又回来
   * 怎么避免重复记：handleFinish 里把 finished 置 true，aboutToDisappear 就不会再记一次
   */
  private startedAt: number = 0;
  private finished: boolean = false;
  @State fav: boolean = false;
  @State showFirstTip: boolean = false;
  @State raceTick: number = 0;
  @State pop: boolean = false;
  // ★★★「动画拉满」第 2 层：胜利粒子进度（0→1 由 animateTo 推）
  @State burstP: number = 0;
  /** ★ 2026-10-13「动画拉满」item ④：顶栏图标按下弹一下 */
  @State private backPressed: boolean = false;
  @State levelUpTo: number = 0;

  aboutToAppear(): void {
    // ★ 联机：对方请求重开 ⇒ 本地也要真正重置棋盘（只清历史是不够的）
    LanMatch.setRestartHandler(() => {
      this.nonce = this.nonce + 1;
      this.diffTick = this.diffTick + 1;
    });
    // 投票暂停：对方请求 ⇒ 弹窗；同意后双方冻结输入（myTurn 恒 false）
    LanMatch.setPauseHandlers(() => {
      promptAction.showDialog({
        title: TG('暂停'),
        message: TG('对方请求暂停，同意吗？'),
        buttons: [{ text: TG('拒绝'), color: '#888888' }, { text: TG('同意'), color: '#2E7D32' }]
      }).then((r: promptAction.ShowDialogSuccessResponse) => {
        LanMatch.answerPause(r.index === 1);
        this.pauseOn = LanMatch.paused;
      }).catch(() => { LanMatch.answerPause(false); });
    }, (ok: boolean) => {
      this.pauseOn = ok;
    });

    // ★ 投票重开（2026-12-13）：对方发 restartReq ⇒ 本端弹窗；同意才真正重置
    LanMatch.setRestartReqHandlers(() => {
      promptAction.showDialog({
        title: TG('重开'),
        message: TG('对手请求重开这一局，同意吗？'),
        buttons: [{ text: TG('拒绝'), color: '#888888' }, { text: TG('同意'), color: '#2E7D32' }]
      }).then((r: promptAction.ShowDialogSuccessResponse) => {
        LanMatch.answerRestart(r.index === 1);
      }).catch(() => { LanMatch.answerRestart(false); });
    }, () => {
      promptAction.showToast({ message: TG('对方拒绝了重开'), duration: 1800 });
    });
    // ★ 路线 E：记下进游戏页的时刻（中途退出时用它算时长）
    this.startedAt = Date.now();
    this.finished = false;
    // ★★★ 2026-11-07 真机 bug（判据 1762 的根因）：**结算弹窗会跨游戏残留**。
    //   `router.pushUrl` 到同一个 GameHost 页时组件被**复用**（@State 不重建），
    //   而 `aboutToAppear` 原来没重置 `showResult`/`lastSolved`/`lastScore`/`lastMs`
    //   ⇒ 上一局赢过的话，新游戏一进来就顶着「🎉 这一局拿下！」+ 上一局的分数
    //   （伦敦塔实测：步数 0 · 对位 1/3 却显示「这一局拿下！」）。
    //   修法：进页就清干净这四项 —— 结算弹窗必须由**本局**的 finish 才能打开。
    this.showResult = false;
    this.aiComment = '';
    this.lastSolved = false;
    this.lastScore = 0;
    this.lastMs = 0;
    const p: Record<string, Object> = router.getParams() as Record<string, Object>;
    if (p && p.id !== undefined) {
      this.gameId = p.id as string;
    }
    // ★ 观战（2026-12-13）：从大厅以 watch 进入 ⇒ 只收不发、不结算
    if (p && p.watch !== undefined && (p.watch as boolean)) {
      this.watchMode = true;
      LanMatch.beginSpectator((d: string) => {
        this.diffTick = this.diffTick + 1;
      }, this.gameId);
    }
    // ★ 动画 ①：从首页带过来的共享元素 id（空串 = 不做共享转场）
    if (p && p.sharedId !== undefined) {
      this.sharedId = p.sharedId as string;
    }
    // ★★★ 2026-10-14 奥森反馈「退出动画还是很诡异」⇒ 根因修：
    //   首页的 flyingId 在 400ms 后清了，但 GameHost 的 sharedId 【一直挂着从不清】
    //   ⇒ 退出时游戏页根容器**还带着 sharedTransition('card-xxx')**，而对面【已无伙伴】
    //   ⇒ 无伙伴的共享元素 = 未定义行为 ⇒ 退出动画诡异 ✗
    //   修法：与首页同步 —— 进入动画走完（Motion.base 260ms + 余量）就清空 sharedId
    //        ⇒ 退出时两端都没有共享元素 ⇒ 只剩干净的 PageTransitionExit ✓
    setTimeout(() => {
      this.sharedId = '';
    }, 420);
    // ★ 必须在 this.gameId 赋值**之后**登记 —— 写在前面时它还是空串（真踩过）
    GameDiff.enter(this.gameId);
    this.meta = findGame(this.gameId);
    // ★ 2026-12-15：排查「同一组 --ps skin/theme 参数下，老游戏九子棋整页深色而新棋白底」——记录此刻的 dark 与强制参数
    console.info('THEMEDBG game=' + this.gameId + ' dark=' + String(this.dark)
      + ' forcedTheme=' + String(AppStorage.get<string>('forcedTheme') ?? '')
      + ' forcedSkin=' + String(AppStorage.get<string>('forcedSkin') ?? '')
      + ' themeBg=' + this.theme().bg + ' skinBg=' + Skin.def().bg);
    if (LanRace.isRacing()) {
      LanRace.setOnChange(() => { this.raceTick = this.raceTick + 1; });
    }
    // ★ 2026-12-09：联机 UI 演示（单机模拟房主）——只用于真机看喊话条/联机提示
    console.info('LANMATCH lanDemo branch flag=' + String(AppStorage.get<string>('lanDemo')) + ' active=' + String(LanMatch.isActive()));
    if (AppStorage.get<string>('lanDemo') === 'true' && !LanMatch.isActive()) {
      LanMatch.begin(true, (_d: string) => {}, this.gameId);
      this.showFirstTip = false;
      // 同时进入竞速态，便于真机查看 HUD
      try { LanRace.hostStart(this.gameId); } catch (e) { /* 无对端时忽略 */ }
    }
    this.fav = ProgressStore.isFavorite(this.gameId);
    // ★ 2026-12-09 学习反馈：第一次玩先把「第一步」入口亮出来
    this.showFirstTip = ProgressStore.playsOf(this.gameId) === 0;
    // 游戏时屏幕常亮（对标项目的 wakelock 体验）
    try {
      window.getLastWindow(getContext(this)).then((w: window.Window) => {
        w.setWindowKeepScreenOn(true);
      }).catch(() => {
        // ★★★ 2026-11-07 交互死角修复：`.then()` 里的失败**不会**被外面那个同步 try/catch 接到
        //   （Promise 的异常是 rejection，不走同步 throw）⇒ 原来常亮静默失效，
        //   玩家玩到一半屏幕黑掉，只会觉得「这游戏自己黑屏」。必须挂 .catch 留痕。
        hilog.warn(0x0000, 'GameHost', 'keepScreenOn(true) rejected');
      });
    } catch (e) {
      // 同步失败（连窗口都拿不到）—— 同样留痕，别静默
      const err = e as BusinessError;
      hilog.warn(0x0000, 'GameHost', 'getLastWindow failed: %{public}s', err.message);
    }
  }

  aboutToDisappear(): void {
    // ★ 先把数字滚动的计时器停掉 —— 否则退出游戏页后它还在推帧改 @State
    //   （本项目纪律：别在后台每帧 setState）
    this.roll.stop();
    // ★★★ 2026-11-01 判据 54 的**第三个出口**（也是最严重的）：
    //   前两轮修了「再来一局」和「重开」，但**「返回列表」/ 顶栏 ‹ / 系统返回键**
    //   走的是页面销毁路径，而这条路径原来**完全没停代打**。
    //   `Hint.autoRun` 是全局 setInterval ⇒ 页面销毁后它仍在跑 ⇒
    //   继续调用**已销毁组件**的 `autoStep()` 改 @State ⇒ 后台空跑 + 潜在崩溃。
    //   ⇒ 页面销毁时必须一次性停干净（代打 + 演示）。
    Hint.stopAllAuto();
    Demo.stopAll();
    // ★★★ 2026-10-23 路线 E：中途退出也要记一条（ok=false）
    //   判据：进了游戏页、且没有走过 handleFinish ⇒ 就是放弃
    //   时长算到退出这一刻；难度用 GameDiff.now()，与结算时同一口径
    hilog.info(0x0000, 'GameLog', 'leave page finished=%{public}s startedAt=%{public}d gid=%{public}s',
      this.finished ? 'Y' : 'N', this.startedAt, this.gameId);
    // ★★★ 2026-11-01 同一个 bug 的**第二个入口**（真机抓到）：
    //   加了 `handleFinish` 的演示保护后，战绩日志里仍然出现了一条
    //   `{"g":"bejeweled","ms":18775,"ok":false}` —— 时长正好等于"进游戏到返回"，
    //   说明**退出时的补记**没被挡住：
    //     进了游戏页 + 没走 handleFinish ⇒ 就当成"放弃"记一条。
    //   而"看了个演示就退出"显然不是"放弃了一局"。
    //   ⇒ 补记也要排除演示期间。
    //   ★ 教训：一个"写记录"的逻辑有几个入口就要挡几个入口 ——
    //     只挡结算、不挡补记，记录照样脏（而日志是回看历史的人唯一能看到的东西）。
    if (!this.finished && this.startedAt > 0 && this.gameId.length > 0 && !Demo.anyRunning()) {
      try {
        const sp: number = Date.now() - this.startedAt;
        GameLog.recordResult(this.gameId, false, this.lastScore, sp, GameDiff.now(), -1);
      } catch (e) {
        // ★ 2026-11-07 交互死角修复（原为空 catch）：这里是「中途退出补记一局」的入口，
        //   写失败同样要留痕 —— 否则「放弃的那一局」凭空消失，7 天曲线对不上。
        const err = e as BusinessError;
        hilog.error(0x0000, 'GameLog', 'recordResult(abandon) failed gid=%{public}s err=%{public}s',
          this.gameId, err.message);
      }
    }
    try {
      window.getLastWindow(getContext(this)).then((w: window.Window) => {
        w.setWindowKeepScreenOn(false);
      }).catch(() => {
        // ★ 2026-11-07 交互死角修复：同上一处 —— 关常亮失败也要留痕，
        //   否则退出游戏后屏幕可能还被钉着常亮（耗电、烧屏）。
        hilog.warn(0x0000, 'GameHost', 'keepScreenOn(false) rejected');
      });
    } catch (e) {
      const err = e as BusinessError;
      hilog.warn(0x0000, 'GameHost', 'getLastWindow failed: %{public}s', err.message);
    }
  }

  // ★★★ 2026-10-17 13:3x 真 BUG 修复（第七轮实测抓到的）：
  //   玩「不等式冲刺」剩 56s → 按 HOME 切后台 30 秒 → 回来只剩 17s
  //   根因：25 个倒计时游戏的 setInterval 每秒无条件减 1，没人管前台/后台
  //   修法：本页 onPageHide 时把 AppClock 置为暂停；onPageShow 时恢复
  //        ⇒ 各倒计时游戏在 tick 里问 AppClock.isPaused()，暂停期跳过
  onPageShow(): void {
    AppClock.show();
  }

  onPageHide(): void {
    AppClock.hide();
  }

  /**
   * ★ 2026-11-26（性能审计 P2）：theme() 原来每帧 new 一个 Theme（build 里有 700+ 处调用，
   *   单帧至少跑 110 处；结算时数字滚动 + 粒子连推 66 帧 ⇒ 每局 7000+ 个临时对象）。
   *   照抄 GamesTab 的做法做两级记忆化：dark 变了才重建。
   */
  private themeCache: Theme | null = null;
  private themeCacheDark: boolean = false;

  private theme(): Theme {
    if (this.themeCache === null || this.themeCacheDark !== this.dark) {
      this.themeCacheDark = this.dark;
      this.themeCache = this.dark ? Theme.dark() : Theme.light();
    }
    return this.themeCache;
  }

  /** 所有游戏结算都走这里 */
  /**
   * ★ 手感：数字**滚动计数**（0 → target，约 610ms）
   *
   * 为什么用 setInterval 而不是 animateTo：
   *   `animateTo` 只能插值**属性**，插不了"显示用的数字" ⇒ 只能自己逐帧推。
   *   缓动取 easeOutCubic（先快后慢）—— 比线性更有"冲上去再稳住"的手感。
   * ⚠️ 重开一局要先清掉上一个计时器，否则数字会抖（已用 countTimer 兜住）
   */
  /**
   * ★ 2026-10-13「动画拉满」item ④：改为**复用公共件** `RollingNumber`（`core/MotionKit.ets`）
   *
   * 为什么搬走：统计页也要"数字滚上去"，两处各写一份必然漂移
   * （这份的缓动/帧数就是我从这里提取出去的原文）。
   * 行为完全不变：18 帧 × 34ms ≈ 610ms、easeOutCubic、收尾写准确值。
   */
  private countUp(target: number, apply: (v: number) => void): void {
    this.roll.to(target, apply);
  }

  private handleFinish(r: GameResult): void {
    // 观战不结算：不弹结算、不记成就/进度
    if (this.watchMode) { return; }
    // ★★★ 2026-11-08 **重入守卫**（verifier-dev 的 P0）：
    //   355 个结算函数里 269 个自带守卫，但 `handleFinish` 这个**总入口不查 `finished`**
    //   （`this.finished` 原来只用于「退出补记」），而 `ProgressStore.finishGame` **无幂等**
    //   ⇒ **任何双 `onFinish` = 双倍 XP + 双写日志**。
    //   触发场景：结算瞬间连点 / AI 代打还在跑 / 某款自己的定时器又调一次。
    //   ⇒ 这一行覆盖 355 款，比逐款补守卫划算。
    if (this.finished) {
      return;
    }
    // ★★★ 2026-11-01（奥森「演示就是一段动画，不计分」的第三时刻）：
    //   **演示期间绝不结算。**
    //   原来这里毫无保护 ⇒ 演示过程中若某款游戏达成胜利条件，
    //   `ProgressStore.finishGame`（加经验/记战绩）和 `GameLog.recordResult`（写日志）
    //   都会照常执行 ⇒ **演示会污染战绩、给玩家白加经验**。
    //   过程 HUD 已遮挡（第 675 轮）、结束状态已恢复（第 661 轮），
    //   但"回看记录里的玩家"看到的还是脏数据 —— 这是第三个时刻。
    //   ★ 用 `Demo.anyRunning()` 而不是各款的 `demoId`：GameHost 看不到子组件的状态，
    //     而 `Demo.live` 本来就是全局活跃集合 ⇒ 一处判断覆盖全部 355 款。
    if (Demo.anyRunning()) {
      return;
    }
    const m: GameMeta | undefined = this.meta;
    const baseXp: number = m ? m.baseXp : 10;
    const factor: number = m ? difficultyFactor(m.difficulty) : 1;
    // ★ 2026-10-29（项目 D ④）：连续打卡 —— 判断「今天是不是第一次解出来」
    //   solvedToday 由 ProgressStore.finishGame 在**今天首胜**时置 true
    //   ⇒ 前后各读一次，翻转了就说明"今天刚打上卡"，给一记叮叮。
    const solvedBefore: boolean = AppStorage.get<boolean>('solvedToday') ?? false;
    const gain: number = ProgressStore.finishGame(r.gameId, r.solved, baseXp, factor * ProgressStore.DIFF_XP[GameDiff.of(r.gameId)], r.score, r.durationMs);
    const solvedAfter: boolean = AppStorage.get<boolean>('solvedToday') ?? false;
    if (!solvedBefore && solvedAfter) {
      Sound.streak();
    }
    // ★★★ 2026-10-23 路线 E：记一局（内部全兜底，写失败也绝不打断结算）
    //   难度用 GameDiff.now()（0 简单 / 1 中等 / 2 困难），与 AI 搜索用的是同一个口径 ✓
    try {
      GameLog.recordResult(r.gameId, r.solved, r.score, r.durationMs,
        GameDiff.now(), r.levelReached ?? -1);
    } catch (e) {
      // ★★★ 2026-11-07 交互死角修复（原为空 catch）：
      //   ✗ 不能弹窗：结算弹窗正开着，再弹一个会打断玩家；
      //   ✓ 但**必须留痕** —— 写失败 = 这一局不进统计/不进 7 天曲线，事后无法追查。
      //   查法：`hdc shell hilog | grep GameLog`，能看到是哪一款（gid）哪一次丢的。
      const err = e as BusinessError;
      hilog.error(0x0000, 'GameLog', 'recordResult failed gid=%{public}s err=%{public}s',
        r.gameId, err.message);
    }
    this.finished = true;      // ★ 路线 E：已结算，退出时不再补记
    // RC813：结算弹窗的「最近 7 局」蜡烛（必须在 GameLog.recordResult 之后：本局已入日志）
    this.refreshScoreTrend(r.gameId);
    // ★★★ 2026-10-29（项目 D ④）：**结算的瞬间必须听得出来成败**
    //   和下面那段触感同源：通关 → win，没通关 → lose
    //   （Sound 内部已判 soundOn 开关 + try/catch，这里不用再兜）
    if (r.solved) {
      Sound.win();
    } else {
      Sound.lose();
    }
    this.lastGain = gain;
    this.lastScore = r.score;
    this.lastMs = r.durationMs;
    this.lastSolved = r.solved;
    this.levelUpTo = AppStorage.get<number>('levelUpTo') ?? 0;
    this.pop = false;
    // ★ 手感（2026-10-12 手感专项）：**结束的瞬间必须有触感**，而且成功/失败要能分辨
    //   · 通关 + 升级  ⇒ celebrate()  三连轻震（大时刻）
    //   · 通关         ⇒ success()    一记略重的
    //   · 没通关       ⇒ fail()       两下短震（和 success 明显不同）
    // ★ 手感：得分与经验**滚上去**（0 → 最终值，约 700ms）
    this.countUp(r.score, (v2: number) => { this.scoreShown = v2; });
    // ★★★ 2026-10-19 真机抓到：结算弹窗显示的是 scoreShown（滚动动画中间值）
    //   实测：游戏内得分 1050，结算里却是 442 —— 动画被打断就停在半路
    //   ⇒ 动画走完（18×34≈612ms）后强制对齐真值，保证显示永远等于 lastScore
    setTimeout(() => { this.scoreShown = r.score; }, 760);
    setTimeout(() => {
      this.countUp(gain, (v2: number) => { this.gainShown = v2; });
    }, 140);
    // ★ 手感：解锁成就 = 大时刻 ⇒ 三连庆祝（优先于普通通关）
    this.newAch = ProgressStore.lastNewAch;
    // ★ 第 1393 轮：本局用过几次提示（由 ProgressStore.finishGame 写进 AppStorage）
    this.lastHintsUsed = AppStorage.get<number>('lastHintsUsed') ?? 0;
    if (r.solved) {
      if (this.levelUpTo > 0 || this.newAch.length > 0) {
        Haptics.celebrate();
        // ★ 2026-10-29（项目 D ④）：升级/解锁成就是"大时刻" ⇒ 换成五音上行。
        //   Sound.win() 已经在上面响过了（handleFinish 开头），这里**再补一记更高的**
        //   —— 两记叠起来才是"大事"，只响 win 太轻。
        // ★★★ 2026-11-03（第 868 轮）**补上"先后"，否则"叠"不成立**：
        //   原来这两句在同一个同步流程里，间隔 < 1ms，
        //   而 `SoundPool.play()` 是**并发多 stream**（不打断前一个）
        //   ⇒ 实际是「两个音效同时响」= 一团噪音，不是"两记叠起来"。
        //   ⇒ 延后 180ms（大约等于 win 音的起手部分），才是真的"前一记 + 后一记"。
        //   ★★★ 2026-11-03（第 887 轮）**修正一个算错一半的时长**：
        //     原来按 "44.1 kHz" 算，实际 wav 头里是 **22050 Hz / 16 bit / 单声道**：
        //       win.wav 18564 字节 ⇒ **420 ms**（不是 210 ms）
        //     所以我原来设的 180 ms 落在这条音的 **43%** 处 ——
        //     听感上是"把前一记**打断**"，不是"接上"。
        //   ⇒ 改成 **300 ms**（420 的 71%）⇒ 前一记快收尾时后一记接上。
        //   ★ 全部五档的真实时长（2026-11-03 从头里读出来的）：
        //       tap 45 ms ｜ win 420 ms ｜ lose 400 ms ｜ levelup 620 ms ｜ streak 280 ms
        setTimeout(() => { Sound.levelUp(); }, 300);
      } else {
        Haptics.success();
      }
    } else {
      Haptics.fail();
    }
    animateTo({ duration: Motion.sheet, curve: Motion.spring() }, () => {
      this.showResult = true;
    });
    // ★ 赛后一句 AI 点评：本地模型优先，失败走规则模板；不阻塞结算
    const cr: CommResult = {
      gameId: r.gameId, score: r.score, best: ProgressStore.prevBest,
      solved: r.solved, durationMs: r.durationMs,
      levelReached: r.levelReached === undefined ? 0 : r.levelReached
    };
    // ★ 先同步给出规则版，模型若有结果再替换（界面永远不空、不卡「生成中」）
    this.aiComment = Commentary.fallback(cr);
    Commentary.generate(cr, (s: string) => { this.aiComment = s; }).then((s: string) => {
      if (s.length > 0) { this.aiComment = s; }
    }).catch(() => { });
    // ★★★「动画拉满」胜利粒子：只在通关时放，和 pop（300ms）同一拍起飞
    //   失败不放 —— 失败的情绪应该是"沉"，不是"散"
    if (r.solved) {
      this.burstP = 0;
      setTimeout(() => {
        // ★★★ 2026-10-19 真机验证后改：原来用 animateTo 改 @State 再传 @Prop，
        //   Canvas 的 @Watch 拿不到中间值 ⇒ 粒子一次都没画出来（8 秒动画也看不到）
        //   ⇒ 改用手动逐帧推进（与 MotionKit.RollingNumber 同一套做法）
        this.burstP = 0;
        let bi: number = 0;
        const bTimer: number = setInterval(() => {
          bi = bi + 1;
          this.burstP = Math.min(1, bi / 30);
          if (bi >= 30) { clearInterval(bTimer); }
        }, 33);
      }, Motion.base + 40);
    }
    // ★★★ 2026-10-14 奥森反馈「每个小游戏的开启动画非常诡异」⇒ 第二个根因修：
    //   原来是 60ms 就置 pop=true ⇒ 而共享元素转场是 Motion.base(260ms)
    //   ⇒ 【两套动画重叠 200ms】：页面还在平移/缩放时，各元素已经在淡入上浮
    //   ⇒ 视觉上就是"诡异"（两种运动叠加，谁也不清楚）
    //   改为等转场【完全结束】再起错峰进场 ⇒ 先"落位"，再"亮起来" ✓
    setTimeout(() => {
      this.pop = true;
    }, Motion.base + 40);   // 260 + 40 = 300ms
  }

  /**
   * ★★★ 2026-11-07（体验升级点 Top 2）：结算「下一款」该挑哪一款
   *
   * 为什么需要：355 款的合集，玩完一局最常见的下一步是"接着玩"；
   *   原来只有「再来一局」和「返回列表 → 重新搜索 → 再点开」⇒ **每局都多一次流失点**。
   *
   * 挑选规则（成本从低到高的三级兜底，**永远返回一款**，除非全库只有当前这一款）：
   *   ① 同分类 且 没通关      —— 最贴"刚才玩这一类玩上瘾"的心理
   *   ② 任意 没通关            —— 还没有"进度包袱"，先扩大覆盖面
   *   ③ 任意一款（全通关时）   —— 合集类 App 的默认行为就是"再来一局别的"
   * 另外两条硬约束：
   *   · **排除当前这款**（否则「下一款」= 同一款，白按）
   *   · 手表/极小屏只从精选 24 款里挑（与 `GamesTab.watchFilter` 同一口径）——
   *     否则会把玩家送到 `placeholder()`「这一款还在路上」，等于送进死胡同
   */
  private nextGameId(): string {
    const restrict: boolean = Bp.isWatch() || Bp.tinyScreen();
    const pool: GameMeta[] = [];
    for (let i = 0; i < GAMES.length; i++) {
      const g: GameMeta = GAMES[i];
      if (g.id === this.gameId) {
        continue;
      }
      if (restrict && !WatchGames.has(g.id)) {
        continue;
      }
      pool.push(g);
    }
    if (pool.length === 0) {
      return '';
    }
    // ★ 2026-11-26（性能审计 P3）：先把「已通关」取一次装进 Set，
    //   原来循环里每项调 hasCleared ⇒ 每次都 split 整条已通关串（355 款时 12.6 万次分配）。
    const clearedOnce: Set<string> = new Set<string>();
    const clearedArr: string[] = ProgressStore.clearedGames();
    for (let ci = 0; ci < clearedArr.length; ci++) {
      clearedOnce.add(clearedArr[ci]);
    }
    // ① 同分类 + 没通关
    const cur: GameMeta | undefined = this.meta;
    if (cur !== undefined) {
      const same: GameMeta[] = [];
      for (let i = 0; i < pool.length; i++) {
        if (pool[i].category === cur.category && !clearedOnce.has(pool[i].id)) {
          same.push(pool[i]);
        }
      }
      if (same.length > 0) {
        return same[Math.floor(Math.random() * same.length)].id;
      }
    }
    // ② 任意没通关
    const fresh: GameMeta[] = [];
    for (let i = 0; i < pool.length; i++) {
      if (!clearedOnce.has(pool[i].id)) {
        fresh.push(pool[i]);
      }
    }
    if (fresh.length > 0) {
      return fresh[Math.floor(Math.random() * fresh.length)].id;
    }
    // ③ 全通关了：随便来一款 —— 永远有下一款
    return pool[Math.floor(Math.random() * pool.length)].id;
  }

  /**
   * ★★★ 2026-11-07：结算 → 原地换到下一款
   *
   * **不用 `router.pushUrl`**：本页已是路由栈顶，再 push 一层会越玩越深，返回键要按 N 次；
   *   而分发链是 `if (this.gameId === 'xxx')` 的一串分支（`@State gameId`）⇒
   *   **改 gameId 就等于换游戏**，页面/路由/返回栈一动不动。
   *
   * 重置三件事（缺一个都会留残留）：
   *   ① 结算状态（否则新游戏一进来就顶着上一局的「这一局拿下！」—— 判据 1762 同一个坑）
   *   ② 代打/演示（它们都是全局 setInterval，不随组件重建而停 —— 判据 54）
   *   ③ `nonce + 1` + `diffTick + 1` 奇偶翻转 ⇒ 子组件**销毁重建**、`autoId` 归零
   *      （与「再来一局」完全同一套，见那边 onClick 的注释）
   */
  private gotoNext(): void {
    const next: string = this.nextGameId();
    if (next.length === 0) {
      return;                       // 理论到不了（355 款里总有别的）；真到了就当没这个按钮
    }
    Hint.stopAllAuto();
    Demo.stopAll();
    this.roll.stop();               // 上一局的得分/经验滚动动画：别让它继续往 @State 里写
    // ★ 顺序要紧：子组件的 `@State diffTotal = GameDiff.sizeNow(...)` 是**字段初始化时**读的，
    //   所以难度必须在下一次 build（子组件构造）之前登记好。
    GameDiff.enter(next);
    this.meta = findGame(next);
    this.fav = ProgressStore.isFavorite(next);
    animateTo({ duration: Motion.fast, curve: Motion.spring() }, () => {
                  //   的 if (this.finished) return 会把第二局及之后每一局吞掉（无结算/无 XP）。
                  this.finished = false;
                  this.startedAt = Date.now();
      this.showResult = false;
      this.lastSolved = false;
      this.lastScore = 0;
      this.lastMs = 0;
      this.lastGain = 0;
      this.lastHintsUsed = 0;
      this.levelUpTo = 0;
      this.newAch = [];
      this.scoreShown = 0;
      this.gainShown = 0;
      this.finished = false;        // 新的一局：中途退出该补记就补记
      this.startedAt = Date.now();  // 时长/放弃记录从这一刻重新算
      this.pop = false;             // 进场动画重播
      this.gameId = next;
      this.nonce = this.nonce + 1;
      this.diffTick = this.diffTick + 1;
    });
    setTimeout(() => {
      this.pop = true;
    }, Motion.base + 40);
  }

/** 未实现的游戏：给个友好的占位，而不是白屏 */
@Builder
    placeholder() {
    Column({ space: Space.md }) {
      Image(this.gameIconRes()).width(56).height(56).objectFit(ImageFit.Contain)
      Text(TG('这一款还在路上')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold)
        .fontColor(this.theme().ink)
      Text(this.meta ? displayName(this.meta) : '')   // ★ 繁體/其它语言都要走 displayName（2026-10-13 模拟器抓到）
        .fontSize(FontSize.sm).fontColor(this.theme().inkSoft)
      Text(TG('玩法：') + this.subTagline())
        .fontSize(FontSize.xs).fontColor(this.theme().inkFaint)
        .textAlign(TextAlign.Center)
      Text(TG('换一款玩玩？')).fontSize(FontSize.xs).fontColor(this.theme().inkFaint)
        .margin({ top: Space.lg })
    }
    .width('100%').height('100%')
    .justifyContent(FlexAlign.Center)
    .padding(Space.xxl)
}

  /**
   * ★ 页面转场（2026-10-13「动画拉满」专项 item ②）
   *
   * 进游戏（`router.pushUrl('pages/GameHost')`，type = Push）：
   *   **从下方轻微上浮 + 淡入** —— 做出"卡片长成了这一页"的方向感
   *   （真正点对点的共享元素转场要 `geometryTransition`，那是 item ①，风险高，这一步先打底）。
   * 返回（type = Pop）：**反向**（往下退 + 淡出），和来路对称。
   *
   * ⚠️ 用 `PageTransitionEnter/Exit` 而**不是** `TransitionEffect`：
   *   后者是组件级转场，挂页面根节点不响应路由事件（`page_transition.d.ts`）。
   * ⚠️ 位移量只给 18vp：357 款游戏页首帧本来就有布局压力，位移一大就看出掉帧。
   */
  pageTransition() {
    PageTransitionEnter({ type: RouteType.Push, duration: Motion.base })
      .translate({ y: 18 })
      .opacity(0)
    // ★ 2026-10-13：退出时长由 Motion.fast(180ms) 改成 Motion.base(260ms)
    //   原因（奥森：「退出回主界面的切换动画十分诡异」）：
    //     进入 260ms、退出只有 180ms ⇒ 一来一回【不对称】⇒ 看着"闪一下"
    //   ⇒ 与进入对称，观感才顺
    PageTransitionExit({ type: RouteType.Pop, duration: Motion.base })
      .translate({ y: 18 })
      .opacity(0)
  }

  /**
   * 结算弹窗里 🎉 的纵向位置（百分比字符串）
   *
   * 为什么需要它：弹窗高度会随界面模式变（padding、行高、按钮高度都跟着 Cell.k 缩放），
   *   而 🎉 的字号是写死的 44 ⇒ 弹窗越高，🎉 在屏幕上就越靠上。
   *   粒子如果固定锚在 72%，elder 模式下会比 emoji 低 11%（约 88vp），看起来像从空气里炸出来。
   *
   * 实测换算（屏高 800vp）：
   *   normal(Cell.k=1)     弹窗 297vp ⇒ 🎉 在 70.1%
   *   elder (Cell.k=1.33)  弹窗 384vp ⇒ 🎉 在 60.8%
   *   simple(Cell.k=0.9)   弹窗 更矮   ⇒ 🎉 在 ≈72.7%
   * ⇒ 用 70 - (k-1)*27 拟合，三点误差都 < 1%
   */
  private burstY(): string {
    const k: number = Cell.k;
    // ★★★ 2026-10-19 真机量后修：原来基准 70%，但实拍量出那个 emoji 中心在 56%
    //   ⇒ 粒子从 emoji 下方 14 个百分点处炸开，不是从 emoji 里钻出来
    //   ⇒ 基准改 56%（大字/简约模式的 -27/级 斜率保留，只是整体上移）
    const y: number = 56 - (k - 1) * 27;
    return y.toFixed(1) + '%';
  }

  /** ★★ 2026-11-01 真机（运动手表 195×195）：顶栏四个按钮原来写死 44×44。
   *   在 195vp 高的屏上，顶栏 + 演示条就吃掉约 100vp，内容区只剩 ~95vp
   *   ⇒ **棋盘与操作区完全不可见**（截图拍到只剩顶栏和演示条）。
   *   ⇒ 极小屏缩小图标，正常屏（≥420vp 高）保持 44 不变。 */
  /** 极小屏判定：高或宽 < 420vp（运动手表 195 / 手表 233 都算） */
  /**
   * ★★★ 2026-11-01 真机（智慧屏 853×533）：**游戏页顶栏按钮没有可见焦点框**。
   *   真机实测：进游戏后按方向键，像素差分 **0** —— 焦点在顶栏移动但屏幕无变化。
   *   根因：`.focusBox()` 按 SDK 文档「只改样式，不管框出不出现」。
   *   ⇒ 自绘：用 onFocus/onBlur 记下是哪个按钮，用 `.border()` 画 4vp 主色框。
   *   4 个按钮（返回 / 收藏 / 帮助 / 重开）+ 难度 = 5 个位置。
   */
  @State private focusIdx: number = -1;
  /** ★ 2026-11-03（第 917 轮）**PC hover**：顶栏哪个按钮在鼠标下（-1 = 无） */
  @State private hdrHover: number = -1;




  private tinyScreen(): boolean {
    return Bp.narrowScreen();   // ★ 第 854 轮：统一到 Bp，别各自实现
  }

  private iconSize(): number {
    return Bp.narrowHeight() ? 30 : 44;
  }

  /** RC813：算「这款游戏最近 ≤7 局得分」（旧→新，来自本机 GameLog）—— 结算弹窗里的蜡烛走势：
   *  open = 上一局得分、close = 本局得分；奥森 2027-01-01：图表统一蜡烛形态，界面不写那两个字。
   *   · 少于 2 局 ⇒ 还没有走势，不画（首局只显示数字）
   *   · 7 局全是 0 分（不以分数计的游戏）⇒ 不画，避免一排零蜡烛
   *   · 负分钳 0（组件按非负几何）；只看当前 gameId 的记录；必须在 GameLog.recordResult 之后调。 */
  private refreshScoreTrend(gid: string): void {
    const recs: PlayRecord[] = GameLog.recent(800);
    const all: number[] = [];
    const allT: number[] = [];
    for (let i = 0; i < recs.length; i++) {
      if (recs[i].g === gid) {
        let v: number = recs[i].s || 0;
        if (v < 0) { v = 0; }
        all.push(v);
        allT.push(recs[i].t);
      }
    }
    const from: number = all.length > 7 ? all.length - 7 : 0;
    const take: number[] = [];
    const takeT: number[] = [];
    let mx: number = 0;
    for (let i = from; i < all.length; i++) {
      take.push(all[i]);
      takeT.push(allT[i]);
      if (all[i] > mx) { mx = all[i]; }
    }
    const okTrend: boolean = take.length >= 2 && mx > 0;
    this.histVals = okTrend ? take : [];
    this.histDates = okTrend ? takeT : [];
    this.histPick = -1;
    console.info('SCORETREND gid=' + gid + ' n=' + this.histVals.length + ' max=' + mx);
  }

  /** RC823：结算弹窗「最近 7 局」蜡烛点选第 i 局（越界忽略） */
  private onHistPick(i: number): void {
    if (i < 0 || i >= this.histVals.length) { return; }
    this.histPick = i;
    try {
      Haptics.tick();
    } catch (e) {
    }
  }

  /** RC823：选中那局的详情 —— 「12月31日 · 得分 1680」（复用既有键 {m}{d}日 / 1月…12月 / 得分 + 本语数字，零新增 i18n） */
  private histDetailText(): string {
    const n: number = this.histVals.length;
    const idx: number = this.histPick;
    if (idx < 0 || idx >= n) { return ''; }
    const ms: number = this.histDates.length === n ? this.histDates[idx] : 0;
    const dt: Date = new Date(ms);
    const men: string[] = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    let m: number = dt.getMonth() + 1;
    if (m < 1) { m = 1; }
    if (m > 12) { m = 12; }
    let ds: string = this.t('{m}{d}日', '{m} {d}');
    ds = ds.replace('{m}', this.t(m + '月', men[m - 1]));
    ds = ds.replace('{d}', Digits(String(dt.getDate()), this.langCode));
    return ds + ' · ' + this.t('得分', 'Score') + ' ' + Digits(String(this.histVals[idx]), this.langCode);
  }

  /** ★ 2026-11-08 复数透传（与 StatsTab/Common 同一口径）：
   *   `tn(zh, en, n, f1?, f2?, f5?)` —— 俄语/阿语等有 2~6 种复数形式的语言靠 f1/f2/f5 选。
   *   ⚠️ 必须摸一下 `this.langCode` 建立 ArkUI 依赖，否则切语言后不重渲染。 */
  private tn(zh: string, en: string, n: number, f1?: string, f2?: string, f5?: string): string {
    const observed: string = this.langCode;
    return TN(zh, en, n, f1, f2, f5);
  }

  /** 已接入整页皮肤的棋类 */
  private skinPageOn(): boolean {
    return this.gameId === 'junqi4' || this.gameId === 'chess' || this.gameId === 'ultimate_tic_tac_toe' || this.gameId === 'dots_boxes'
      || this.gameId === 'tidal_four' || this.gameId === 'nine_morris' || this.gameId === 'banqi'
      || this.gameId === 'pentago' || this.gameId === 'haul' || this.gameId === 'muster'
      || this.gameId === 'tripod' || this.gameId === 'the_green' || this.gameId === 'curb_kiss' || this.gameId === 'quoridor' || this.gameId === 'quarto'
      || this.gameId === 'triad' || this.gameId === 'hidato' || this.gameId === 'yote' || this.gameId === 'bagh_chal' || this.gameId === 'surakarta' || this.gameId === 'dara' || this.gameId === 'dobutsu_shogi' || this.gameId === 'fanorona' || this.gameId === 'onitama' || this.gameId === 'cribbage' || this.gameId === 'lines_of_action' || this.gameId === 'light_trails' || this.gameId === 'shobu' || this.gameId === 'tchoukaillon' || this.gameId === 'cantstop' || this.gameId === 'ur' || this.gameId === 'pyramid' || this.gameId === 'gin_rummy' || this.gameId === 'pylos' || this.gameId === 'kamisado' || this.gameId === 'hive';
  }

  /** 内容容易超过可用高的游戏：保持顶部对齐，避免居中后上下被切 */
  private contentTall(): boolean {
    return this.gameId === 'word_search' || this.gameId === 'crossword' || this.gameId === 'sudoku'
      || this.gameId === 'nonogram' || this.gameId === 'solitaire' || this.gameId === 'spider_solitaire'
      || this.gameId === 'freecell' || this.gameId === 'mahjong_solitaire' || this.gameId === 'hitori'
      || this.gameId === 'kakuro' || this.gameId === 'kenken'
      // ★ 2026-12-14：新四局（棋盘 + 自带按钮行）也属「高内容」——居中时底部按钮会压到联机浮层
      || this.gameId === 'amazons' || this.gameId === 'breakthrough'
      || this.gameId === 'konane' || this.gameId === 'tafl';
  }

  /** 游戏图标：优先用 gico_<id>.png 位图，没有就退回通用手柄图 */
  private gameIconRes(): Resource {
    const r = GameIcons.res(this.gameId);
    return r !== undefined ? r : $r('app.media.ui_gamepad');
  }

  /** ★ RC763：屏幕色温观察源（暖/冷叠层；'system'/'neutral' 不叠色） */
  @StorageProp('colorTemp') colorTemp: string = 'system';

  @Builder
  tempVeil() {
    if (ViewTune.tempActive(this.colorTemp)) {
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor(ViewTune.tempVeil(this.colorTemp))
        .hitTestBehavior(HitTestMode.None)
        .accessibilityLevel('no')
    }
  }

  build() {
    Stack({ alignContent: Alignment.Center }) {
    // ★★★ 2026-11-03（第 927 轮）**判据 273 的落地：主容器不能用 Bottom 对齐**
    //   同一个 bug 在首页已经修过一次（`GamesTab.ets:799`，见第 926 轮）：
    //     `Stack(alignContent: Bottom)` + 内容比容器高 ⇒ **向上溢出 ⇒ 顶部被静默裁掉**。
    //   这里 Stack 只包一个主 Column（顶栏 + 游戏区），Column **没有 `.height('100%')`**
    //   ⇒ 高度由内容决定 ⇒ 矮屏/大棋盘时内容超高 ⇒
    //     **顶栏（‹ 返回 / 标题 / ? / 难度 / ↻）整块被裁掉** —— 玩家会**回不去**。
    //   ⇒ 改 `Top`：顶栏一定在顶部；万一内容超高，被裁的是底部（可以滚动/可接受），
    //     而不是"回不去的按钮"。
    //   ⚠️ `Splash.ets:908` 的 `Bottom` **不用改** —— 它只包一个 `Text`（标语贴底），
    //     内容恒定小于容器，Bottom 是它的正确语义。
    Stack({ alignContent: Alignment.Top }) {
      Column() {
        // ── 顶栏 ──
        // ★★★ 2026-11-04（第 1170 轮）**奥森报的：「收藏」「?」等图标挤到一起**
        //
        //   根因：这个 `Row()` **没有 `space` 参数**，5 个元素（‹ ☆ ? 难度 ↻）的间距
        //        全靠各自的 `.margin()` 撑 —— 而实际只有 `?` 有 `.margin({right: Space.sm})`：
        //          ‹  ：无 margin ｜ ☆ ：**无 margin** ← 漏 ｜ 难度：无 ｜ ↻：无
        //        ⇒ **4 个间隙里有 3 个是 0** ⇒ 视觉上挤成一坨。
        //
        //   ⇒ 改成由 `Row` 的 `space` 统一管间距，并删掉 `?` 那个 margin（否则双倍）。
        //
        //   ⚠️ 空间预算（判据 465：常量要在最小尺寸上验）：
        //      Space.sm = 10vp ｜ Space.xs = 6vp
        //      960/853/440（5 元素 × 44）：5×44 + 4×10 = 260（+padding 32 = 292）<< 屏宽 ✅
        //      233/195（4 元素 × 30，☆ 已 visibility.None 不占位）：
        //        用 sm：4×30 + 3×10 = 150（+32 = 182）⇒ 195 上余量仅 13，偏紧
        //        **改用 xs**：4×30 + 3×6 = 138（+32 = 170）⇒ 余量 25 ✅
        // RC682：仅窄屏长标题分支收紧相邻控件间隙（10→6vp），给两行标题留出宽度；普通标题原sm。
        Row({ space: (this.tinyScreen() || this.narrowLongTitle()) ? Space.xs : Space.sm }) {
          Text(this.rtl() ? '›' : '‹')
            .accessibilityText(this.t('返回', 'Back'))
            .fontSize(this.iconSize() < 44 ? 22 : 30)
            .fontColor(this.theme().ink)
            .width(this.iconSize()).height(this.iconSize())
            .textAlign(TextAlign.Center)
            .backgroundColor(this.theme().surface)
            .borderRadius(Radius.full)
            .shadow(Shadow.card)
            // ★ item ④：游戏页最常点的就是它 ⇒ 按下必须"弹一下"（1 → 1.08 → 1）
            .scale({ x: this.backPressed ? IconPress.scale : 1, y: this.backPressed ? IconPress.scale : 1 })
            .animation({ duration: Motion.fast, curve: Motion.snap() })
            // ★★★ 2026-11-01：**原来是 focusBox 但没有 focusable** ⇒
            //   电视/键盘用户进游戏后，顶栏按钮根本拿不到焦点（连"重开"都按不到）。
            .focusable(Tv.on())
            .id('hdr-0')
            // ★★★ 2026-11-03（第 917 轮）**PC hover：顶栏是游戏页最常点的区域**。
            //   原来只有按下的 1.08 弹动（`IconPress`）+ 电视焦点框，
            //   **鼠标划过没有任何反馈**。GameCard（Common.ets:922）与
            //   底部标签栏（Index.ets:441）都有 hover ⇒ 顶栏不该缺。
            //   ⚠️ 用**阴影加深 + 背景提亮**表达 hover，不叠加 scale
            //      （否则会与 `backPressed` 的 1.08 相乘）。
            .onHover((isHover: boolean) => {
              if (!(Bp.isDesktop() || Bp.isLg())) { return; }
              animateTo({ duration: Motion.fast, curve: Motion.snap() }, () => {
                this.hdrHover = isHover ? 0 : -1;
              });
            })
            .backgroundColor(this.hdrHover === 0 ? this.theme().surfaceAlt : this.theme().surface)

            .border(Tv.focusBorder(this.focusIdx === 0))
            .onFocus(() => { this.focusIdx = 0; })
            .onBlur(() => { if (this.focusIdx === 0) { this.focusIdx = -1; } })
            .onTouch((e: TouchEvent) => {
              this.backPressed = IconPress.onTouch(this.backPressed, e);
            })
            .onClick(() => {
              Haptics.tap();
              Back.go();
            })

          // ★★ 2026-11-01 真机（手表 195×195）：标题列在 195vp 上也是多余的 ——
          //   顶栏 44 + 演示条 38 已经吃掉 109vp，内容区只剩 86vp。
          //   ⇒ 极小屏**不显示标题**（玩家刚点进来，知道自己在玩什么），
          //     用空 Row 占 layoutWeight(1) 把「难度 / 重开」推到右侧，保持顶栏不变形。
          if (!Bp.hideGameTitle()) {
            Column({ space: 2 }) {
              Text((this.meta ? displayName(this.meta) : '') + (this.watchMode ? ' · ' + TG('观战中') : ''))
                // ★★ 2026-11-01 真机（手表 195×195）：标题原来没限行，窄屏上被压成
                //   **一字一行**的竖排（截图拍到「缺/运/算/符」竖着摞）。⇒ 单行 + 省略号。
                // ★★★ 2026-12-01 真机（780 英文 Continuous Recognition）：可用宽仅 ~60vp，
                //   标题只剩 "Conti…"、副标题 "Remem…" ⇒ 窄屏长名改两行、副标题让位。
                .fontSize(this.gameId === 'one_more_run' ? FontSize.md : (this.narrowLongTitle() ? FontSize.xxs : (this.tinyScreen() ? FontSize.md : FontSize.xl)))
                .minFontSize(8)
                // RC682：窄长分支优先于tinyScreen，实际以xxs12两行显示；普通标题仍原md/xl单行，min8/Ellipsis保留。
                .maxFontSize(this.gameId === 'one_more_run' ? FontSize.md : (this.narrowLongTitle() ? FontSize.xxs : (this.tinyScreen() ? FontSize.md : FontSize.xl)))
                .fontWeight(FontWeight.Bold)
                .fontColor(this.skinPageOn() ? Skin.inkColor(this.theme().ink) : this.theme().ink)
                .maxLines(this.longTitleTwoLine() ? 2 : 1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
              // ★ 2026-12-08（设计参照 Wordle/Threes!）：顶栏只留游戏名，不再放会折行的标语；
              //   玩法说明统一在「?」页，顶栏保持单信息。
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)
            // RC682：仅窄长标题把16vp左外边距缩为6vp，多让10vp；其它标题原值不动。
            .margin({ start: LengthMetrics.vp(this.narrowLongTitle() ? Space.xs : Space.md) })
          } else {
            Row() {}.layoutWeight(1)
          }

          // ★★ 2026-11-01 真机（运动手表 195×195）：顶栏一行要放 5 个元素（‹ ☆ ? 难度 ↻），
          //   195vp 宽根本放不下 ——「普通」和「↻」被切到屏幕外（截图拍到）。
          //   ⇒ 极小屏**减元素**（收藏/帮助次要，让位给返回/难度/重开），这正是"降级"。
          // ★★★ 2026-11-02（第 841 轮）**手表真机抓到**：
          //   这里原来用 `if (!this.tinyScreen())` 把 **☆ 和 ? 一起**藏起来，
          //   注释写「收藏/帮助次要」，实际把**帮助也砍了** ⇒
          //   手表（233/195）上玩家永远打不开说明页 —— 而手表最需要"怎么看"。
          //   ⇒ 改成：只把 **☆** 在极小屏隐藏（`visibility.None` 不占位），
          //     **? 始终显示**。这样不动任何大括号配对，风险最低。
          Image($r('app.media.ui_star'))
            .objectFit(ImageFit.Contain)
            .opacity(this.fav ? 1 : 0.45)
            // ★ 2026-11-08：改用 `Bp.hideFav()`（width < 300），**不再跟着 narrowScreen 收紧到 460**。
            //   理由：440 宽竖屏手机上顶栏 5 个按钮（‹ ☆ ? 普通 ↻ ≈ 200vp）放得下，
            //   隐藏收藏是**不可逆的体验损失**；只有 195 手表那种确实放不下才隐藏。
            //   （`?` 帮助任何尺寸都不隐藏 —— 2026-11-02 手表真机教训）
            .visibility(Bp.hideFav() ? Visibility.None : Visibility.Visible)
            // ★★★ 2026-11-01：**原来是 focusBox 但没有 focusable** ⇒
            //   电视/键盘用户进游戏后，顶栏按钮根本拿不到焦点（连"重开"都按不到）。
            .backgroundColor(this.hdrHover === 1 ? this.theme().surfaceAlt : Color.Transparent)
            .borderRadius(Radius.full)
            .focusable(Tv.on())
            .id('hdr-1')
            // ★ 2026-11-03（第 918 轮）PC hover（同 hdr-0 的做法：只改背景，不叠加 scale）
            .onHover((isHover: boolean) => {
              if (!(Bp.isDesktop() || Bp.isLg())) { return; }
              animateTo({ duration: Motion.fast, curve: Motion.snap() }, () => {
                this.hdrHover = isHover ? 1 : -1;
              });
            })

            .border(Tv.focusBorder(this.focusIdx === 1))
            .onFocus(() => { this.focusIdx = 1; })
            .onBlur(() => { if (this.focusIdx === 1) { this.focusIdx = -1; } })
            .width(this.iconSize()).height(this.iconSize())
            .backgroundColor(this.theme().surface)
            .borderRadius(Radius.full)
            .shadow(Shadow.card)
            .animation({ duration: Motion.fast, curve: Motion.spring() })
            // ★ 2026-11-08 读屏：纯图标按钮，必须说清按下去做什么（含状态）
            .accessibilityText(this.t(this.fav ? '取消收藏这个游戏' : '收藏这个游戏',
              this.fav ? 'Remove this game from favourites' : 'Add this game to favourites'))
            .accessibilityLevel('yes')
            .onClick(() => {
              const now: boolean = ProgressStore.toggleFavorite(this.gameId);
              animateTo({ duration: Motion.fast, curve: Motion.spring() }, () => {
                this.fav = now;
              });
            })

          Image($r('app.media.ui_help'))
            .objectFit(ImageFit.Contain)
            // ★★★ 2026-11-01：**原来是 focusBox 但没有 focusable** ⇒
            //   电视/键盘用户进游戏后，顶栏按钮根本拿不到焦点（连"重开"都按不到）。
            .focusable(Tv.on())
            .id('hdr-2')

            .border(Tv.focusBorder(this.focusIdx === 2))
            .onFocus(() => { this.focusIdx = 2; })
            .onBlur(() => { if (this.focusIdx === 2) { this.focusIdx = -1; } })
            .accessibilityText(TG('玩法说明'))
            .width(this.iconSize()).height(this.iconSize())
            .backgroundColor(this.theme().surface)
            .borderRadius(Radius.full)
            .shadow(Shadow.card)
            // ★ 2026-11-04（第 1170 轮）：删掉 `.margin({ right: Space.sm })` ——
            //   间距已由顶栏 `Row({ space: ... })` 统一管，留着会变成 space + sm 双倍
            .onClick(() => {
              Haptics.tap();   // ★ 2026-10-19 按压反馈
              router.pushUrl({ url: 'pages/GuidePage', params: { id: this.gameId } });
            })


          // 难度选择：点一下循环切 简单 → 普通 → 困难
          // ★ 手感：**视觉胶囊保持小巧，但点击热区撑到 44vp**
          //   实测原热区只有 44.3 × 24.0 vp（高度差一半）—— 手指点不准。
          //   做法：外面套一层 44vp 高的 Row 做居中，胶囊本身尺寸/圆角/配色一律不动。
          // ★ 手感：**点击热区 ≥44vp**
          //   实测原热区 44.3 × 24.0 vp（高度差一半，手指点不准）。
          //   ⚠️ 踩过的坑：外面套一层 Row 定高**不生效** ——
          //   `dumpLayout` 报的仍是内部 Text 的尺寸（ArkUI 的命中区跟着最内层文本走）。
          //   ⇒ 必须**直接给 Text 定高**；左右内边距保留，上下内边距去掉（高度已由 height 决定）。
          Text(this.diffLabel())
            // ★ 电视/键盘：难度胶囊也要能拿焦点（原来完全没有 focusable）
            .focusable(Tv.on())
            .id('hdr-3')

            .border(Tv.focusBorder(this.focusIdx === 3))
            .onFocus(() => { this.focusIdx = 3; })
            .onBlur(() => { if (this.focusIdx === 3) { this.focusIdx = -1; } })
            .onKeyEvent((e: KeyEvent) => {
              if (!Tv.on()) { return; }
              // 难度胶囊上按 OK 等价于点一下（切难度）——原来是完全按不到
              if (Tv.handleKey(e, () => {
                Haptics.tap();
                Hint.stopAllAuto();          // 同 onClick：切难度前停代打
                const next: number = (ProgressStore.diffOf(this.gameId) + 1) % ProgressStore.DIFF_COUNT;
                ProgressStore.setDiff(this.gameId, next);
                this.diffTick = this.diffTick + 1;
                this.nonce = this.nonce + 1;
              })) { e.stopPropagation(); }
            })
            .fontSize(FontSize.xxs).fontWeight(FontWeight.Bold)
            .fontColor(Accent.textOn(this.theme().isDark, this.diffColor()))
            .height(Layout.touchMin)
            .textAlign(TextAlign.Center)
            .padding({ left: Space.snug, right: Space.snug })
            .backgroundColor(this.theme().surfaceAlt)
            .borderRadius(Radius.full)
            .accessibilityGroup(true)
            .accessibilityText(this.diffLabel())
            .accessibilityLevel('yes')
            .onClick(() => {
              Haptics.tap();
              // ★★★ 2026-11-01 判据 56 的**第 4 个出口**：切难度。
              //   这里原来只 `diffTick+1` + `nonce+1`（组件重建、按钮显示会复位），
              //   但 **`Hint.autoRun` 的全局计时器还在** ⇒ AI 会继续在新难度上自己玩。
              //   ⇒ 切难度前先把代打停掉。
              Hint.stopAllAuto();
              const next: number = (ProgressStore.diffOf(this.gameId) + 1) % ProgressStore.DIFF_COUNT;
              ProgressStore.setDiff(this.gameId, next);
              this.diffTick = this.diffTick + 1;
              this.nonce = this.nonce + 1;
            })

          Image($r('app.media.ui_restart'))
            .objectFit(ImageFit.Contain)
            // ★ 电视/键盘：重开也要能拿焦点（原来完全没有 focusable ⇒ 电视上按不到重开）
            .backgroundColor(this.hdrHover === 4 ? this.theme().surfaceAlt : Color.Transparent)
            .borderRadius(Radius.full)
            .focusable(Tv.on())
            .id('hdr-4')
            // ★ 2026-11-03（第 918 轮）PC hover（同 hdr-0：只改背景，不叠加 scale）
            .onHover((isHover: boolean) => {
              if (!(Bp.isDesktop() || Bp.isLg())) { return; }
              animateTo({ duration: Motion.fast, curve: Motion.snap() }, () => {
                this.hdrHover = isHover ? 4 : -1;
              });
            })

            .border(Tv.focusBorder(this.focusIdx === 4))
            .onFocus(() => { this.focusIdx = 4; })
            .onBlur(() => { if (this.focusIdx === 4) { this.focusIdx = -1; } })
            .onKeyEvent((e: KeyEvent) => {
              if (!Tv.on()) { return; }
              if (Tv.handleKey(e, () => {
                Haptics.tap();
                Hint.stopAllAuto();          // 同 onClick：停代打 + 强制重建
                if (LanMatch.isActive()) {
                  LanMatch.sendRestartReq();   // ★ 投票重开：先问对方
                } else {
                  this.nonce = this.nonce + 1;
                  this.diffTick = this.diffTick + 1;
                }
              })) { e.stopPropagation(); }
            })
            .accessibilityText(this.t('重新开始', 'Restart'))
            .width(this.iconSize()).height(this.iconSize())
            .backgroundColor(this.theme().surface)
            .borderRadius(Radius.full)
            .shadow(Shadow.card)
            .onClick(() => {
              // ★★★ 2026-11-01 与「再来一局」同一个病（判据 54 发现的第二个出口）：
              //   只 `nonce + 1` 走 `@Watch('onRestart')` ⇒ 组件不重建 ⇒
              //   游戏自己的 `autoId` 不归零 ⇒ 按钮继续显示"停代打"（虽然计时器已停）。
              //   ⇒ 同样先停代打、再切 diffTick 强制重建。
              Haptics.tap();   // ★ 2026-11-03（第 899 轮）补：重开是重要动作，应有触感
              Hint.stopAllAuto();
              if (LanMatch.isActive()) {
                LanMatch.sendRestartReq();   // ★ 投票重开：对方同意后双方才重置
              } else {
                this.nonce = this.nonce + 1;
                this.diffTick = this.diffTick + 1;
              }
            })
        }
        .width('100%')
        // ★★★ 2026-11-01 真机（运动手表 195×195）：**顶栏吃掉了 38% 的屏高**。
        //   实测 dumpLayout：顶栏 Row y 117~381 = **264px = 88vp**，
        //   而里面按钮只有 30vp（极小屏 iconSize）⇒ padding 上 28 + 下 16 = 44vp 白吃。
        //   后果：游戏内容 Scroll 只剩 y 381~441 = **60px = 20vp** ⇒ 一屏什么都看不见。
        //   ⇒ 极小屏 padding 收到 6/6（省 ~32vp），正常屏保持原样。
        .padding({
          left: this.tinyScreen() ? Space.xs : Space.lg,
          right: this.tinyScreen() ? Space.xs : Space.lg,
          top: this.tinyScreen() ? Space.xs : Space.xl,
          bottom: this.tinyScreen() ? Space.xs : Space.md
        })

        if (LanRace.isRacing()) {
        Row({ space: Space.sm }) {
          Image($r('app.media.ui_flag')).width(14).height(14).objectFit(ImageFit.Contain)
          Text(this.t('竞速', 'Race'))
            .fontSize(FontSize.xs).fontWeight(FontWeight.Bold).fontColor(this.theme().ink)
          Text(LanRace.myRank() > 0
            ? this.t('名次', 'Rank') + ' ' + String(LanRace.myRank())
            : this.t('等待完成', 'waiting to finish'))
            .fontSize(FontSize.xs).fontColor(this.theme().inkSoft)
          Text(LanRace.scoresOf().length > 0
            ? this.t('最好', 'Best') + ' ' + (LanRace.ranked()[0].ms / 1000).toFixed(2) + 's'
            : '')
            .fontSize(FontSize.xs).fontColor(this.theme().inkFaint).layoutWeight(1).textAlign(TextAlign.End)
        }
        .width('100%')
        .padding({ left: Space.md, right: Space.md, top: Space.xs, bottom: Space.xs })
        .backgroundColor(this.theme().surface)
      }

      if (this.showFirstTip) {
        Row({ space: Space.sm }) {
          Text(this.t('第一次玩？先看「第一步」', 'First time? Check the first step'))
            .fontSize(FontSize.xs).fontColor(this.theme().ink)
            .layoutWeight(1).maxLines(2)
          Text(this.t('去看看', 'Show me'))
            .fontSize(FontSize.xs).fontWeight(FontWeight.Bold)
            .fontColor(Accent.inkOn(this.accentColor()))
            .padding({ left: 10, right: 10, top: 6, bottom: 6 })
            .backgroundColor(this.accentColor()).borderRadius(Radius.full)
        }
        .width('100%')
        .padding({ left: Space.md, right: Space.md, top: Space.xs, bottom: Space.xs })
        .onClick(() => {
          this.showFirstTip = false;
          router.pushUrl({ url: 'pages/GuidePage', params: { id: this.gameId } });
        })
      }

      // 观战横幅：游戏自己的状态行仍会写「轮到你」，这里明确说明只能看
      if (this.watchMode) {
        Row({ space: Space.xs }) {
          Image($r('app.media.ui_star'))
            .width(14).height(14).objectFit(ImageFit.Contain).opacity(0.85)
            .accessibilityLevel('no')
          Text(TG('观战中 · 只能看，不能操作'))
            .fontSize(FontSize.xxs)
            .fontColor(this.theme().inkSoft)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }
        .width('100%')
        .padding({ left: Space.md, right: Space.md, top: 2, bottom: 2 })
        .backgroundColor(this.theme().surfaceAlt)
        .borderRadius(Radius.sm)
      }

      // 联机暂停条（投票暂停）
      if (LanMatch.isActive() && !this.watchMode) {
        Row({ space: Space.sm }) {
          Text(this.pauseOn ? TG('已暂停 · 点继续恢复') : '')
            .fontSize(FontSize.xs)
            .fontColor(this.theme().inkSoft)
            .layoutWeight(1)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
          Button(TG(this.pauseOn ? '继续' : '暂停'))
            .fontSize(FontSize.xs)
            .fontColor(this.theme().ink)
            .backgroundColor(this.theme().surfaceAlt)
            .borderRadius(Radius.sm)
            .height(28)
            .onClick(() => {
              Haptics.tap();
              if (this.pauseOn) {
                LanMatch.resume();
                this.pauseOn = false;
              } else {
                LanMatch.requestPause();
              }
            })
        }
        .width('100%')
        .padding({ left: Space.md, right: Space.sm, top: 2, bottom: 2 })
      }

      // ── 游戏区（直接内联，不走 @Builder）──
        Column() {
          if (this.gameId === 'g2048') {
            if (this.diffTick % 2 === 0) {
              G2048({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              G2048({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'ab_reversal_oddball') {
            if (this.diffTick % 2 === 0) {
              GAbReversalOddball({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GAbReversalOddball({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'action_sequence_recall') {
            if (this.diffTick % 2 === 0) {
              GActionSequenceRecall({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GActionSequenceRecall({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'affix_factory') {
            if (this.diffTick % 2 === 0) {
              GAffixFactory({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GAffixFactory({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'akari') {
            if (this.diffTick % 2 === 0) {
              GAkari({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GAkari({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'algebraic_balance') {
            if (this.diffTick % 2 === 0) {
              GAlgebraicBalance({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GAlgebraicBalance({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'algebraic_inequality_solver') {
            if (this.diffTick % 2 === 0) {
              GAlgebraicInequalitySolver({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GAlgebraicInequalitySolver({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'alphabet_sudoku') {
            if (this.diffTick % 2 === 0) {
              GAlphabetSudoku({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GAlphabetSudoku({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'anagram_definition') {
            if (this.diffTick % 2 === 0) {
              GAnagramDefinition({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GAnagramDefinition({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'angle_finder') {
            if (this.diffTick % 2 === 0) {
              GAngleFinder({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GAngleFinder({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'area_perimeter_match') {
            if (this.diffTick % 2 === 0) {
              GAreaPerimeterMatch({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GAreaPerimeterMatch({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'arithmetic_chain') {
            if (this.diffTick % 2 === 0) {
              GArithmeticChain({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GArithmeticChain({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'associative_pairs') {
            if (this.diffTick % 2 === 0) {
              GAssociativePairs({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GAssociativePairs({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'attentional_blink') {
            if (this.diffTick % 2 === 0) {
              GAttentionalBlink({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GAttentionalBlink({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'attentional_blink_probe') {
            if (this.diffTick % 2 === 0) {
              GAttentionalBlinkProbe({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GAttentionalBlinkProbe({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'balance_scale') {
            if (this.diffTick % 2 === 0) {
              GBalanceScale({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GBalanceScale({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'base_conversion_run') {
            if (this.diffTick % 2 === 0) {
              GBaseConversionRun({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GBaseConversionRun({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'base_shift') {
            if (this.diffTick % 2 === 0) {
              GBaseShift({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GBaseShift({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'bejeweled') {
            if (this.diffTick % 2 === 0) {
              GBejeweled({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GBejeweled({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'binary_code') {
            if (this.diffTick % 2 === 0) {
              GBinaryCode({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GBinaryCode({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'binary_matrix_rank') {
            if (this.diffTick % 2 === 0) {
              GBinaryMatrixRank({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GBinaryMatrixRank({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'binary_matrix_rank_all') {
            if (this.diffTick % 2 === 0) {
              GBinaryMatrixRankAll({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GBinaryMatrixRankAll({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'binary_puzzle') {
            if (this.diffTick % 2 === 0) {
              GBinaryPuzzle({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GBinaryPuzzle({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'binary_scale_balance') {
            if (this.diffTick % 2 === 0) {
              GBinaryScaleBalance({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GBinaryScaleBalance({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'binomial_match') {
            if (this.diffTick % 2 === 0) {
              GBinomialMatch({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GBinomialMatch({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'blink_detector') {
            if (this.diffTick % 2 === 0) {
              GBlinkDetector({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GBlinkDetector({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'block_count_3d') {
            if (this.diffTick % 2 === 0) {
              GBlockCount3d({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GBlockCount3d({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'block_escape') {
            if (this.diffTick % 2 === 0) {
              GBlockEscape({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GBlockEscape({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'block_stacking_physics') {
            if (this.diffTick % 2 === 0) {
              GBlockStackingPhysics({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GBlockStackingPhysics({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'box_completion') {
            if (this.diffTick % 2 === 0) {
              GBoxCompletion({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GBoxCompletion({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'breakout') {
            if (this.diffTick % 2 === 0) {
              GBreakout({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GBreakout({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'bridges') {
            if (this.diffTick % 2 === 0) {
              GBridges({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GBridges({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'bridges_all') {
            if (this.diffTick % 2 === 0) {
              GBridgesAll({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GBridgesAll({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'bubble_shooter') {
            if (this.diffTick % 2 === 0) {
              GBubbleShooter({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GBubbleShooter({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'calculation_sprint') {
            if (this.diffTick % 2 === 0) {
              GCalculationSprint({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GCalculationSprint({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'card_counting_memory') {
            if (this.diffTick % 2 === 0) {
              GCardCountingMemory({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GCardCountingMemory({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'category_fluency') {
            if (this.diffTick % 2 === 0) {
              GCategoryFluency({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GCategoryFluency({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'chain_reaction') {
            if (this.diffTick % 2 === 0) {
              GChainReaction({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GChainReaction({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'chalk_and_talk') {
            if (this.diffTick % 2 === 0) {
              GChalkAndTalk({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GChalkAndTalk({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'change_blindness') {
            if (this.diffTick % 2 === 0) {
              GChangeBlindness({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GChangeBlindness({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'shogi') {
            if (this.diffTick % 2 === 0) {
              GShogi({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GShogi({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'chinese_checkers') {
            if (this.diffTick % 2 === 0) {
              GChineseCheckers({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GChineseCheckers({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'junqi') {
            if (this.diffTick % 2 === 0) {
              GJungqi({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GJungqi({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'dominoes') {
            GDominoes({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'video_poker') {
            GVideoPoker({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'blackjack') {
            GBlackjack({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'y_game') {
            GYGame({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'alquerque') {
            GAlquerque({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'oware') {
            GOware({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'santorini') {
            GSantorini({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'yavalath') {
            GYavalath({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'battleship') {
            GBattleship({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'hex') {
            GHex({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'backgammon') {
            GBackgammon({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'nine_holes') {
            GNineHoles({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'order_chaos') {
            GOrderChaos({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'sim') {
            GSim({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'ultimate_tic_tac_toe') {
            GUltimateTTT({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'quarto') {
            GQuarto({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'quoridor') {
            GQuoridor({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'dots_boxes') {
            GDotsBoxes({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'tripod') {
            GTripod({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'haul') {
            GHaul({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'muster') {
            GMuster({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'the_green') {
            GTheGreen({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'curb_kiss') {
            GCurbKiss({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'pentago') {
            GPentago({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'banqi') {
            GBanqi({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'nine_morris') {
            GMorris({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'tidal_four') {
            GTidalFour({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'one_line') {
            GOneLine({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'one_more_run') {
            GOneMoreRun({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'junqi4') {
            GJunqi4({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'draughts') {
            if (this.diffTick % 2 === 0) {
              GDraughts({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GDraughts({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'three_kingdoms') {
      GThreeKingdoms({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
    } else if (this.gameId === 'jungle') {
            if (this.diffTick % 2 === 0) {
              GJungle({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GJungle({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'chess') {
            if (this.diffTick % 2 === 0) {
              GChess({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GChess({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'xiangqi') {
            if (this.diffTick % 2 === 0) {
              GXiangqi({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GXiangqi({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'ludo') {
            if (this.diffTick % 2 === 0) {
              GLudo({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GLudo({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'checkers') {
            if (this.diffTick % 2 === 0) {
              GCheckers({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GCheckers({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'chimp_test') {
            if (this.diffTick % 2 === 0) {
              GChimpTest({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GChimpTest({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'choice_reaction_time') {
            if (this.diffTick % 2 === 0) {
              GChoiceReactionTime({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GChoiceReactionTime({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'circuit_connect') {
            if (this.diffTick % 2 === 0) {
              GCircuitConnect({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GCircuitConnect({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'classic_maze') {
            if (this.diffTick % 2 === 0) {
              GClassicMaze({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GClassicMaze({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'cognate_catch') {
            if (this.diffTick % 2 === 0) {
              GCognateCatch({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GCognateCatch({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'collatz') {
            if (this.diffTick % 2 === 0) {
              GCollatz({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GCollatz({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'color_flood') {
            if (this.diffTick % 2 === 0) {
              GColorFlood({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GColorFlood({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'color_match') {
            if (this.diffTick % 2 === 0) {
              GColorMatch({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GColorMatch({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'color_maze_nav') {
            if (this.diffTick % 2 === 0) {
              GColorMazeNav({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GColorMazeNav({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'color_word_match_up') {
            if (this.diffTick % 2 === 0) {
              GColorWordMatchUp({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GColorWordMatchUp({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'common_denominator') {
            if (this.diffTick % 2 === 0) {
              GCommonDenominator({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GCommonDenominator({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'compass_maze') {
            if (this.diffTick % 2 === 0) {
              GCompassMaze({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GCompassMaze({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'complex_folding_nets') {
            if (this.diffTick % 2 === 0) {
              GComplexFoldingNets({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GComplexFoldingNets({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'compound_connect') {
            if (this.diffTick % 2 === 0) {
              GCompoundConnect({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GCompoundConnect({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'conjunction_search') {
            if (this.diffTick % 2 === 0) {
              GConjunctionSearch({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GConjunctionSearch({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'connect_four') {
            if (this.diffTick % 2 === 0) {
              GConnectFour({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GConnectFour({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'consonant_reconstruct') {
            if (this.diffTick % 2 === 0) {
              GConsonantReconstruct({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GConsonantReconstruct({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'context_clues') {
            if (this.diffTick % 2 === 0) {
              GContextClues({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GContextClues({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'continuous_paired_associate') {
            if (this.diffTick % 2 === 0) {
              GContinuousPairedAssociate({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GContinuousPairedAssociate({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'continuous_recognition') {
            if (this.diffTick % 2 === 0) {
              GContinuousRecognition({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GContinuousRecognition({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'conundrum_anagram') {
            if (this.diffTick % 2 === 0) {
              GConundrumAnagram({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GConundrumAnagram({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'corsi_backward_span') {
            if (this.diffTick % 2 === 0) {
              GCorsiBackwardSpan({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GCorsiBackwardSpan({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'corsi_blocks') {
            if (this.diffTick % 2 === 0) {
              GCorsiBlocks({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GCorsiBlocks({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'countdown_math') {
            if (this.diffTick % 2 === 0) {
              GCountdownMath({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GCountdownMath({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'counting_sheep') {
            if (this.diffTick % 2 === 0) {
              GCountingSheep({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GCountingSheep({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'counting_span') {
            if (this.diffTick % 2 === 0) {
              GCountingSpan({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GCountingSpan({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'cross_section_slice') {
            if (this.diffTick % 2 === 0) {
              GCrossSectionSlice({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GCrossSectionSlice({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'crossword') {
            if (this.diffTick % 2 === 0) {
              GCrossword({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GCrossword({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'crown') {
            if (this.diffTick % 2 === 0) {
              GCrown({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GCrown({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'crypto_arithmetic') {
            if (this.diffTick % 2 === 0) {
              GCryptoArithmetic({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GCryptoArithmetic({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'cryptogram') {
            if (this.diffTick % 2 === 0) {
              GCryptogram({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GCryptogram({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'cryptogram_all') {
            if (this.diffTick % 2 === 0) {
              GCryptogramAll({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GCryptogramAll({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'cube_net_fold') {
            if (this.diffTick % 2 === 0) {
              GCubeNetFold({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GCubeNetFold({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'd2_attention') {
            if (this.diffTick % 2 === 0) {
              GD2Attention({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GD2Attention({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'definition_dash') {
            if (this.diffTick % 2 === 0) {
              GDefinitionDash({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GDefinitionDash({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'delayed_match_sample') {
            if (this.diffTick % 2 === 0) {
              GDelayedMatchSample({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GDelayedMatchSample({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'digit_span_reverse') {
            if (this.diffTick % 2 === 0) {
              GDigitSpanReverse({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GDigitSpanReverse({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'digit_swap_eq') {
            if (this.diffTick % 2 === 0) {
              GDigitSwapEq({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GDigitSwapEq({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'directions_recall') {
            if (this.diffTick % 2 === 0) {
              GDirectionsRecall({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GDirectionsRecall({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'distractor_matrix') {
            if (this.diffTick % 2 === 0) {
              GDistractorMatrix({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GDistractorMatrix({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'divided_attention') {
            if (this.diffTick % 2 === 0) {
              GDividedAttention({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GDividedAttention({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'divisibility_dash') {
            if (this.diffTick % 2 === 0) {
              GDivisibilityDash({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GDivisibilityDash({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'dnms') {
            if (this.diffTick % 2 === 0) {
              GDnms({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GDnms({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'dominosa') {
            if (this.diffTick % 2 === 0) {
              GDominosa({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GDominosa({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'doodle_jump') {
            if (this.diffTick % 2 === 0) {
              GDoodleJump({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GDoodleJump({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'double_n_back') {
            if (this.diffTick % 2 === 0) {
              GDoubleNBack({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GDoubleNBack({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'double_trouble') {
            if (this.diffTick % 2 === 0) {
              GDoubleTrouble({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GDoubleTrouble({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'dual_coding') {
            if (this.diffTick % 2 === 0) {
              GDualCoding({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GDualCoding({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'dual_mirror') {
            if (this.diffTick % 2 === 0) {
              GDualMirror({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GDualMirror({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'dual_task_memory') {
            if (this.diffTick % 2 === 0) {
              GDualTaskMemory({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GDualTaskMemory({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'dynamic_salience') {
            if (this.diffTick % 2 === 0) {
              GDynamicSalience({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GDynamicSalience({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'einstein_riddle') {
            if (this.diffTick % 2 === 0) {
              GEinsteinRiddle({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GEinsteinRiddle({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'etymology_origin') {
            if (this.diffTick % 2 === 0) {
              GEtymologyOrigin({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GEtymologyOrigin({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'etymon_oddball') {
            if (this.diffTick % 2 === 0) {
              GEtymonOddball({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GEtymonOddball({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'event_timeline_memory') {
            if (this.diffTick % 2 === 0) {
              GEventTimelineMemory({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GEventTimelineMemory({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'exponent_tower') {
            if (this.diffTick % 2 === 0) {
              GExponentTower({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GExponentTower({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'face_name_association') {
            if (this.diffTick % 2 === 0) {
              GFaceNameAssociation({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GFaceNameAssociation({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'face_trait_association') {
            if (this.diffTick % 2 === 0) {
              GFaceTraitAssociation({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GFaceTraitAssociation({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'fact_binder') {
            if (this.diffTick % 2 === 0) {
              GFactBinder({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GFactBinder({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'factor_finder') {
            if (this.diffTick % 2 === 0) {
              GFactorFinder({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GFactorFinder({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'feature_matrix_recall') {
            if (this.diffTick % 2 === 0) {
              GFeatureMatrixRecall({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GFeatureMatrixRecall({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'feature_matrix_recall_all') {
            if (this.diffTick % 2 === 0) {
              GFeatureMatrixRecallAll({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GFeatureMatrixRecallAll({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'fibonacci_merge') {
            if (this.diffTick % 2 === 0) {
              GFibonacciMerge({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GFibonacciMerge({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'fillomino') {
            if (this.diffTick % 2 === 0) {
              GFillomino({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GFillomino({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'find_word') {
            if (this.diffTick % 2 === 0) {
              GFindWord({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GFindWord({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'flanker_test') {
            if (this.diffTick % 2 === 0) {
              GFlankerTest({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GFlankerTest({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'flappy') {
            if (this.diffTick % 2 === 0) {
              GFlappy({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GFlappy({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'focus_tunnel') {
            if (this.diffTick % 2 === 0) {
              GFocusTunnel({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GFocusTunnel({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'fraction_match') {
            if (this.diffTick % 2 === 0) {
              GFractionMatch({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GFractionMatch({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'fraction_matcher') {
            if (this.diffTick % 2 === 0) {
              GFractionMatcher({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GFractionMatcher({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'fractional_pizza') {
            if (this.diffTick % 2 === 0) {
              GFractionalPizza({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GFractionalPizza({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'freecell') {
            if (this.diffTick % 2 === 0) {
              GFreecell({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GFreecell({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'frequency_tap') {
            if (this.diffTick % 2 === 0) {
              GFrequencyTap({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GFrequencyTap({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'futoshiki') {
            if (this.diffTick % 2 === 0) {
              GFutoshiki({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GFutoshiki({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'game24') {
            if (this.diffTick % 2 === 0) {
              GGame24({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GGame24({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'gear_rotation') {
            if (this.diffTick % 2 === 0) {
              GGearRotation({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GGearRotation({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'gear_train_direction') {
            if (this.diffTick % 2 === 0) {
              GGearTrainDirection({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GGearTrainDirection({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'geometric_vision') {
            if (this.diffTick % 2 === 0) {
              GGeometricVision({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GGeometricVision({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'ghost_tap') {
            if (this.diffTick % 2 === 0) {
              GGhostTap({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GGhostTap({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'go9') {
            if (this.diffTick % 2 === 0) {
              GGo9({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GGo9({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'go_no_go') {
            if (this.diffTick % 2 === 0) {
              GGoNoGo({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GGoNoGo({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'gokigen_naname') {
            if (this.diffTick % 2 === 0) {
              GGokigenNaname({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GGokigenNaname({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'gomoku') {
            if (this.diffTick % 2 === 0) {
              GGomoku({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GGomoku({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'grammar_police') {
            if (this.diffTick % 2 === 0) {
              GGrammarPolice({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GGrammarPolice({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'grammar_sort') {
            if (this.diffTick % 2 === 0) {
              GGrammarSort({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GGrammarSort({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'graph_coordinate_plot') {
            if (this.diffTick % 2 === 0) {
              GGraphCoordinatePlot({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GGraphCoordinatePlot({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'gravity_sort') {
            if (this.diffTick % 2 === 0) {
              GGravitySort({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GGravitySort({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'grid_displacement') {
            if (this.diffTick % 2 === 0) {
              GGridDisplacement({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GGridDisplacement({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'grocery_list') {
            if (this.diffTick % 2 === 0) {
              GGroceryList({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GGroceryList({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'hanoi') {
            if (this.diffTick % 2 === 0) {
              GHanoi({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GHanoi({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'heyawake') {
            if (this.diffTick % 2 === 0) {
              GHeyawake({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GHeyawake({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'hitori') {
            if (this.diffTick % 2 === 0) {
              GHitori({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GHitori({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'hitori_all') {
            if (this.diffTick % 2 === 0) {
              GHitoriAll({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GHitoriAll({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'homophone_hunt') {
            if (this.diffTick % 2 === 0) {
              GHomophoneHunt({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GHomophoneHunt({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'hue_sort') {
            if (this.diffTick % 2 === 0) {
              GHueSort({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GHueSort({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'inequality_balance_ops') {
            if (this.diffTick % 2 === 0) {
              GInequalityBalanceOps({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GInequalityBalanceOps({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'inequality_dash') {
            if (this.diffTick % 2 === 0) {
              GInequalityDash({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GInequalityDash({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'interlock_puzzle') {
            if (this.diffTick % 2 === 0) {
              GInterlockPuzzle({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GInterlockPuzzle({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'kakurasu_sums') {
            if (this.diffTick % 2 === 0) {
              GKakurasuSums({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GKakurasuSums({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'kakuro') {
            if (this.diffTick % 2 === 0) {
              GKakuro({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GKakuro({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'kakuro_mini') {
            if (this.diffTick % 2 === 0) {
              GKakuroMini({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GKakuroMini({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'kenken') {
            if (this.diffTick % 2 === 0) {
              GKenken({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GKenken({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'klotski') {
            if (this.diffTick % 2 === 0) {
              GKlotski({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GKlotski({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'kurodoko') {
            if (this.diffTick % 2 === 0) {
              GKurodoko({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GKurodoko({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'laser_link') {
            if (this.diffTick % 2 === 0) {
              GLaserLink({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GLaserLink({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'laser_reflect') {
            if (this.diffTick % 2 === 0) {
              GLaserReflect({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GLaserReflect({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'letter_bridge') {
            if (this.diffTick % 2 === 0) {
              GLetterBridge({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GLetterBridge({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'letter_cancellation') {
            if (this.diffTick % 2 === 0) {
              GLetterCancellation({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GLetterCancellation({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'letter_frequency_scan') {
            if (this.diffTick % 2 === 0) {
              GLetterFrequencyScan({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GLetterFrequencyScan({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'letter_grid_swapper') {
            if (this.diffTick % 2 === 0) {
              GLetterGridSwapper({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GLetterGridSwapper({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'life_game') {
            if (this.diffTick % 2 === 0) {
              GLifeGame({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GLifeGame({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'lighthouses') {
            if (this.diffTick % 2 === 0) {
              GLighthouses({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GLighthouses({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'lights_out') {
            if (this.diffTick % 2 === 0) {
              GLightsOut({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GLightsOut({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'lock_pattern') {
            if (this.diffTick % 2 === 0) {
              GLockPattern({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GLockPattern({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'logical_syllogisms') {
            if (this.diffTick % 2 === 0) {
              GLogicalSyllogisms({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GLogicalSyllogisms({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'magic_squares') {
            if (this.diffTick % 2 === 0) {
              GMagicSquares({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GMagicSquares({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'magnets') {
            if (this.diffTick % 2 === 0) {
              GMagnets({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GMagnets({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'mahjong_solitaire') {
            if (this.diffTick % 2 === 0) {
              GMahjongSolitaire({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GMahjongSolitaire({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'mancala') {
            if (this.diffTick % 2 === 0) {
              GMancala({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GMancala({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'mandala_recall') {
            if (this.diffTick % 2 === 0) {
              GMandalaRecall({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GMandalaRecall({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'mandelbrot') {
            if (this.diffTick % 2 === 0) {
              GMandelbrot({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GMandelbrot({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'mastermind') {
            if (this.diffTick % 2 === 0) {
              GMastermind({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GMastermind({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'masyu') {
            if (this.diffTick % 2 === 0) {
              GMasyu({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GMasyu({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'match3') {
            if (this.diffTick % 2 === 0) {
              GMatch3({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GMatch3({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'math_guess') {
            if (this.diffTick % 2 === 0) {
              GMathGuess({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GMathGuess({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'math_maze') {
            if (this.diffTick % 2 === 0) {
              GMathMaze({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GMathMaze({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'math_path') {
            if (this.diffTick % 2 === 0) {
              GMathPath({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GMathPath({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'matrix_multiplier') {
            if (this.diffTick % 2 === 0) {
              GMatrixMultiplier({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GMatrixMultiplier({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'matrix_multiplier_match') {
            if (this.diffTick % 2 === 0) {
              GMatrixMultiplierMatch({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GMatrixMultiplierMatch({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'matrix_reasoning') {
            if (this.diffTick % 2 === 0) {
              GMatrixReasoning({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GMatrixReasoning({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'maze_nav_3d') {
            if (this.diffTick % 2 === 0) {
              GMazeNav3d({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GMazeNav3d({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'memory') {
            if (this.diffTick % 2 === 0) {
              GMemory({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GMemory({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'memory_matrix') {
            if (this.diffTick % 2 === 0) {
              GMemoryMatrix({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GMemoryMatrix({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'memory_palace') {
            if (this.diffTick % 2 === 0) {
              GMemoryPalace({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GMemoryPalace({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'mental_abacus') {
            if (this.diffTick % 2 === 0) {
              GMentalAbacus({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GMentalAbacus({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'mental_calendar') {
            if (this.diffTick % 2 === 0) {
              GMentalCalendar({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GMentalCalendar({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'mental_mapping') {
            if (this.diffTick % 2 === 0) {
              GMentalMapping({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GMentalMapping({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'mental_rotation') {
            if (this.diffTick % 2 === 0) {
              GMentalRotation({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GMentalRotation({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'minesweeper') {
            if (this.diffTick % 2 === 0) {
              GMinesweeper({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GMinesweeper({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'mirror_image') {
            if (this.diffTick % 2 === 0) {
              GMirrorImage({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GMirrorImage({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'mirror_maze') {
            if (this.diffTick % 2 === 0) {
              GMirrorMaze({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GMirrorMaze({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'mirror_tracing') {
            if (this.diffTick % 2 === 0) {
              GMirrorTracing({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GMirrorTracing({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'missing_operator') {
            if (this.diffTick % 2 === 0) {
              GMissingOperator({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GMissingOperator({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'missing_vowels') {
            if (this.diffTick % 2 === 0) {
              GMissingVowels({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GMissingVowels({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'modular_clock_arithmetic') {
            if (this.diffTick % 2 === 0) {
              GModularClockArithmetic({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GModularClockArithmetic({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'modulo_clock') {
            if (this.diffTick % 2 === 0) {
              GModuloClock({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GModuloClock({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'modulo_path') {
            if (this.diffTick % 2 === 0) {
              GModuloPath({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GModuloPath({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'multi_track_counter') {
            if (this.diffTick % 2 === 0) {
              GMultiTrackCounter({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GMultiTrackCounter({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'multiple_object_tracking') {
            if (this.diffTick % 2 === 0) {
              GMultipleObjectTracking({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GMultipleObjectTracking({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'n_back') {
            if (this.diffTick % 2 === 0) {
              GNBack({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GNBack({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'narrative_recall') {
            if (this.diffTick % 2 === 0) {
              GNarrativeRecall({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GNarrativeRecall({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'navon_hierarchical') {
            if (this.diffTick % 2 === 0) {
              GNavonHierarchical({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GNavonHierarchical({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'negative_space_detection') {
            if (this.diffTick % 2 === 0) {
              GNegativeSpaceDetection({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GNegativeSpaceDetection({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'nim') {
            if (this.diffTick % 2 === 0) {
              GNim({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GNim({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'nonogram') {
            if (this.diffTick % 2 === 0) {
              GNonogram({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GNonogram({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'norinori') {
            if (this.diffTick % 2 === 0) {
              GNoriNori({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GNoriNori({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'number_bonds') {
            if (this.diffTick % 2 === 0) {
              GNumberBonds({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GNumberBonds({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'number_bonds_all') {
            if (this.diffTick % 2 === 0) {
              GNumberBondsAll({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GNumberBondsAll({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'numerical_estimation') {
            if (this.diffTick % 2 === 0) {
              GNumericalEstimation({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GNumericalEstimation({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'nurikabe') {
            if (this.diffTick % 2 === 0) {
              GNurikabe({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GNurikabe({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'object_displacement') {
            if (this.diffTick % 2 === 0) {
              GObjectDisplacement({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GObjectDisplacement({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'object_shuffle') {
            if (this.diffTick % 2 === 0) {
              GObjectShuffle({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GObjectShuffle({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'odd_even_flash') {
            if (this.diffTick % 2 === 0) {
              GOddEvenFlash({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GOddEvenFlash({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'odd_one_out') {
            if (this.diffTick % 2 === 0) {
              GOddOneOut({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GOddOneOut({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'odd_rotation') {
            if (this.diffTick % 2 === 0) {
              GOddRotation({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GOddRotation({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'one_letter_shift') {
            if (this.diffTick % 2 === 0) {
              GOneLetterShift({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GOneLetterShift({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'operation_span') {
            if (this.diffTick % 2 === 0) {
              GOperationSpan({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GOperationSpan({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'orbit_tap') {
            if (this.diffTick % 2 === 0) {
              GOrbitTap({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GOrbitTap({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'oxymoron_hunt') {
            if (this.diffTick % 2 === 0) {
              GOxymoronHunt({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GOxymoronHunt({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'palindrome_builder') {
            if (this.diffTick % 2 === 0) {
              GPalindromeBuilder({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GPalindromeBuilder({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'pangram_sprint') {
            if (this.diffTick % 2 === 0) {
              GPangramSprint({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GPangramSprint({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'paper_folding') {
            if (this.diffTick % 2 === 0) {
              GPaperFolding({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GPaperFolding({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'path_finder') {
            if (this.diffTick % 2 === 0) {
              GPathFinder({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GPathFinder({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'path_intersect') {
            if (this.diffTick % 2 === 0) {
              GPathIntersect({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GPathIntersect({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'path_recall') {
            if (this.diffTick % 2 === 0) {
              GPathRecall({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GPathRecall({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'pattern_sequence_draw') {
            if (this.diffTick % 2 === 0) {
              GPatternSequenceDraw({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GPatternSequenceDraw({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'chopsticks') {
            GChopsticks({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'pig') {
            GPig({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'pente') {
            GPente({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'ataxx') {
            GPataxx({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'gobblet') {
            GPGobblet({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'liars_dice') {
            GLiarsDice({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'yote') {
            GYote({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'triad') {
            GTriad({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'hidato') {
            GHidato({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'bagh_chal') {
            GBaghChal({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'surakarta') {
            GSurakarta({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'dara') {
            GDara({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'dobutsu_shogi') {
            GDobutsu({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'fanorona') {
            GFanorona({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'onitama') {
            GOnitama({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'cribbage') {
            GCribbage({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'lines_of_action') {
            GLinesOfAction({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'light_trails') {
            GLightTrails({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'pylos') {
            GPylos({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
        } else if (this.gameId === 'kamisado') {
          GKamisado({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
        } else if (this.gameId === 'hive') {
          GHive({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
        } else if (this.gameId === 'durak') {
          GDurak({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
        } else if (this.gameId === 'dvonn') {
          GDvon({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
        } else if (this.gameId === 'lunar_lander') {
          GLunar({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'connect6') {
            GConnect6({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'seega') {
            GSeega({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'cheat') {
            GCheat({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'gin_rummy') {
            GGinRummy({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'pyramid') {
            GPyramid({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'ur') {
            GUr({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'cantstop') {
            GCanStop({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'tchoukaillon') {
            GTchoukaillon({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'shobu') {
            GShobu({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'grundy') {
            GGrundy({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'treblecross') {
            GTreblecross({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'kayles') {
            GKayles({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'hearts') {
            GHearts({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'goofspiel') {
            GGoofspiel({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'euclid') {
            GEuclid({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'wythoff') {
            GWythoff({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'knights_knaves') {
            GKnightsKnaves({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'monty_hall') {
            GMonty({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'n_queens') {
            GNQueens({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'knight') {
            GKnight({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'slingshot') {
            GSlingshot({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'whac') {
            GWhac({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'lemonade') {
            GLemon({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'bulls_cows') {
            GBulls({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'rps') {
            GRps({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'thirty') {
            GThirty({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'shutbox') {
            GShutBox({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'toadfrog') {
            GToadFrog({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'farkle') {
            GFarkle({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'old_maid') {
            GOldMaid({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'go_fish') {
            GGoFish({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'crazy_eights') {
            GCrazyEights({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'yahtzee') {
            GYahtzee({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'chomp') {
            GChomp({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'domineering') {
            GDomineering({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'abalone') {
            GAbalone({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'kalah') {
            GKalah({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'beat_track') {
            GBeatTrack({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'tafl') {
            GTafl({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'konane') {
            GKonane({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'breakthrough') {
            GBreakthrough({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'amazons') {
            GAmazons({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
          } else if (this.gameId === 'peg_solitaire') {
            if (this.diffTick % 2 === 0) {
              GPegSolitaire({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GPegSolitaire({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'percentage_peak') {
            if (this.diffTick % 2 === 0) {
              GPercentagePeak({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GPercentagePeak({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'percentage_shopping') {
            if (this.diffTick % 2 === 0) {
              GPercentageShopping({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GPercentageShopping({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'peripheral_focus') {
            if (this.diffTick % 2 === 0) {
              GPeripheralFocus({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GPeripheralFocus({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'perspective_shift_view') {
            if (this.diffTick % 2 === 0) {
              GPerspectiveShiftView({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GPerspectiveShiftView({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'perspective_taking') {
            if (this.diffTick % 2 === 0) {
              GPerspectiveTaking({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GPerspectiveTaking({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'phonetic_guess') {
            if (this.diffTick % 2 === 0) {
              GPhoneticGuess({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GPhoneticGuess({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'pipes') {
            if (this.diffTick % 2 === 0) {
              GPipes({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GPipes({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'pixel_mimic') {
            if (this.diffTick % 2 === 0) {
              GPixelMimic({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GPixelMimic({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'polyomino_tiling') {
            if (this.diffTick % 2 === 0) {
              GPolyominoTiling({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GPolyominoTiling({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'pong') {
            if (this.diffTick % 2 === 0) {
              GPong({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GPong({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'portmanteau_split') {
            if (this.diffTick % 2 === 0) {
              GPortmanteauSplit({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GPortmanteauSplit({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'posner_spatial_cueing') {
            if (this.diffTick % 2 === 0) {
              GPosnerSpatialCueing({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GPosnerSpatialCueing({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'prime_factor_trees') {
            if (this.diffTick % 2 === 0) {
              GPrimeFactorTrees({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GPrimeFactorTrees({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'prime_gap_hunt') {
            if (this.diffTick % 2 === 0) {
              GPrimeGapHunt({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GPrimeGapHunt({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'prime_hunter') {
            if (this.diffTick % 2 === 0) {
              GPrimeHunter({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GPrimeHunter({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'probe_digit_span') {
            if (this.diffTick % 2 === 0) {
              GProbeDigitSpan({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GProbeDigitSpan({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'pythagorean_triple_builder') {
            if (this.diffTick % 2 === 0) {
              GPythagoreanTripleBuilder({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GPythagoreanTripleBuilder({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'quick_math') {
            if (this.diffTick % 2 === 0) {
              GQuickMath({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GQuickMath({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'radical_roots') {
            if (this.diffTick % 2 === 0) {
              GRadicalRoots({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GRadicalRoots({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'reading_span') {
            if (this.diffTick % 2 === 0) {
              GReadingSpan({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GReadingSpan({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'reflex_tap') {
            if (this.diffTick % 2 === 0) {
              GReflexTap({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GReflexTap({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'relational_memory') {
            if (this.diffTick % 2 === 0) {
              GRelationalMemory({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GRelationalMemory({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'reverse_stroop') {
            if (this.diffTick % 2 === 0) {
              GReverseStroop({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GReverseStroop({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'reversi') {
            if (this.diffTick % 2 === 0) {
              GReversi({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GReversi({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'rhyme_master') {
            if (this.diffTick % 2 === 0) {
              GRhymeMaster({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GRhymeMaster({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'rhythm_master') {
            if (this.diffTick % 2 === 0) {
              GRhythmMaster({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GRhythmMaster({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'roman_arithmetic') {
            if (this.diffTick % 2 === 0) {
              GRomanArithmetic({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GRomanArithmetic({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'room_inspector') {
            if (this.diffTick % 2 === 0) {
              GRoomInspector({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GRoomInspector({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'rotating_maze') {
            if (this.diffTick % 2 === 0) {
              GRotatingMaze({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GRotatingMaze({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'rule_switcher') {
            if (this.diffTick % 2 === 0) {
              GRuleSwitcher({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GRuleSwitcher({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'running_memory_span') {
            if (this.diffTick % 2 === 0) {
              GRunningMemorySpan({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GRunningMemorySpan({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'schulte') {
            if (this.diffTick % 2 === 0) {
              GSchulte({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GSchulte({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'sdmt') {
            if (this.diffTick % 2 === 0) {
              GSdmt({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GSdmt({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'semantic_association') {
            if (this.diffTick % 2 === 0) {
              GSemanticAssociation({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GSemanticAssociation({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'semantic_distance') {
            if (this.diffTick % 2 === 0) {
              GSemanticDistance({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GSemanticDistance({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'semantic_link') {
            if (this.diffTick % 2 === 0) {
              GSemanticLink({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GSemanticLink({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'sentence_unscramble') {
            if (this.diffTick % 2 === 0) {
              GSentenceUnscramble({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GSentenceUnscramble({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'sequence_sleuth') {
            if (this.diffTick % 2 === 0) {
              GSequenceSleuth({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GSequenceSleuth({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'sequence_stack') {
            if (this.diffTick % 2 === 0) {
              GSequenceStack({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GSequenceStack({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'set_theory_venn') {
            if (this.diffTick % 2 === 0) {
              GSetTheoryVenn({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GSetTheoryVenn({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'shadow_pivot') {
            if (this.diffTick % 2 === 0) {
              GShadowPivot({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GShadowPivot({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'shape_shifter') {
            if (this.diffTick % 2 === 0) {
              GShapeShifter({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GShapeShifter({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'shell_game') {
            if (this.diffTick % 2 === 0) {
              GShellGame({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GShellGame({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'shikaku') {
            if (this.diffTick % 2 === 0) {
              GShikaku({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GShikaku({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'sieve_visualizer') {
            if (this.diffTick % 2 === 0) {
              GSieveVisualizer({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GSieveVisualizer({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'silent_letter_search') {
            if (this.diffTick % 2 === 0) {
              GSilentLetterSearch({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GSilentLetterSearch({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'silhouette_match') {
            if (this.diffTick % 2 === 0) {
              GSilhouetteMatch({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GSilhouetteMatch({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'silhouette_match_ortho') {
            if (this.diffTick % 2 === 0) {
              GSilhouetteMatchOrtho({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GSilhouetteMatchOrtho({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'simon_command') {
            if (this.diffTick % 2 === 0) {
              GSimonCommand({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GSimonCommand({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'simon_says') {
            if (this.diffTick % 2 === 0) {
              GSimonSays({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GSimonSays({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'simon_sequence') {
            if (this.diffTick % 2 === 0) {
              GSimonSequence({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GSimonSequence({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'skyscrapers') {
            if (this.diffTick % 2 === 0) {
              GSkyscrapers({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GSkyscrapers({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'slide15') {
            if (this.diffTick % 2 === 0) {
              GSlide15({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GSlide15({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'slide_puzzle') {
            if (this.diffTick % 2 === 0) {
              GSlidePuzzle({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GSlidePuzzle({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'slitherlink') {
            if (this.diffTick % 2 === 0) {
              GSlitherlink({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GSlitherlink({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'snake') {
            if (this.diffTick % 2 === 0) {
              GSnake({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GSnake({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'snake_3d') {
            if (this.diffTick % 2 === 0) {
              GSnake3D({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GSnake3D({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'sokoban') {
            if (this.diffTick % 2 === 0) {
              GSokoban({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GSokoban({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'solitaire') {
            if (this.diffTick % 2 === 0) {
              GSolitaire({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GSolitaire({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'sopt') {
            if (this.diffTick % 2 === 0) {
              GSopt({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GSopt({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'sorting_visualizer') {
            if (this.diffTick % 2 === 0) {
              GSortingVisualizer({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GSortingVisualizer({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'source_monitoring') {
            if (this.diffTick % 2 === 0) {
              GSourceMonitoring({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GSourceMonitoring({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'spatial_cabinet_memory') {
            if (this.diffTick % 2 === 0) {
              GSpatialCabinetMemory({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GSpatialCabinetMemory({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'spatial_conflict') {
            if (this.diffTick % 2 === 0) {
              GSpatialConflict({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GSpatialConflict({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'spelling_sprint') {
            if (this.diffTick % 2 === 0) {
              GSpellingSprint({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GSpellingSprint({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'spider_solitaire') {
            if (this.diffTick % 2 === 0) {
              GSpiderSolitaire({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GSpiderSolitaire({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'spoonerism_solver') {
            if (this.diffTick % 2 === 0) {
              GSpoonerismSolver({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GSpoonerismSolver({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'spotlight_track') {
            if (this.diffTick % 2 === 0) {
              GSpotlightTrack({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GSpotlightTrack({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'staircase_memory') {
            if (this.diffTick % 2 === 0) {
              GStaircaseMemory({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GStaircaseMemory({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'sternberg_task') {
            if (this.diffTick % 2 === 0) {
              GSternbergTask({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GSternbergTask({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'stop_signal') {
            if (this.diffTick % 2 === 0) {
              GStopSignal({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GStopSignal({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'story_builder') {
            if (this.diffTick % 2 === 0) {
              GStoryBuilder({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GStoryBuilder({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'stroop_number_size') {
            if (this.diffTick % 2 === 0) {
              GStroopNumberSize({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GStroopNumberSize({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'stroop_test') {
            if (this.diffTick % 2 === 0) {
              GStroopTest({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GStroopTest({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'subitizing_rush') {
            if (this.diffTick % 2 === 0) {
              GSubitizingRush({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GSubitizingRush({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'sudoku') {
            if (this.diffTick % 2 === 0) {
              GSudoku({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GSudoku({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'sudoku_hex') {
            if (this.diffTick % 2 === 0) {
              GSudokuHex({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GSudokuHex({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'sum_pyramid') {
            if (this.diffTick % 2 === 0) {
              GSumPyramid({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GSumPyramid({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'sum_snake') {
            if (this.diffTick % 2 === 0) {
              GSumSnake({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GSumSnake({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'switch_task') {
            if (this.diffTick % 2 === 0) {
              GSwitchTask({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GSwitchTask({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'syllable_stack') {
            if (this.diffTick % 2 === 0) {
              GSyllableStack({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GSyllableStack({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'symbol_digit_assoc') {
            if (this.diffTick % 2 === 0) {
              GSymbolDigitAssoc({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GSymbolDigitAssoc({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'symbol_logic') {
            if (this.diffTick % 2 === 0) {
              GSymbolLogic({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GSymbolLogic({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'symbolic_flanker') {
            if (this.diffTick % 2 === 0) {
              GSymbolicFlanker({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GSymbolicFlanker({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'symmetry') {
            if (this.diffTick % 2 === 0) {
              GSymmetry({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GSymmetry({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'symmetry_span') {
            if (this.diffTick % 2 === 0) {
              GSymmetrySpan({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GSymmetrySpan({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'tangle_fix') {
            if (this.diffTick % 2 === 0) {
              GTangleFix({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GTangleFix({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'tangram') {
            if (this.diffTick % 2 === 0) {
              GTangram({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GTangram({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'tapa') {
            if (this.diffTick % 2 === 0) {
              GTapa({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GTapa({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'target_10') {
            if (this.diffTick % 2 === 0) {
              GTarget10({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GTarget10({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'target_number') {
            if (this.diffTick % 2 === 0) {
              GTargetNumber({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GTargetNumber({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'task_switching') {
            if (this.diffTick % 2 === 0) {
              GTaskSwitching({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GTaskSwitching({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'temporal_order') {
            if (this.diffTick % 2 === 0) {
              GTemporalOrder({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GTemporalOrder({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'temporal_order_judgment') {
            if (this.diffTick % 2 === 0) {
              GTemporalOrderJudgment({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GTemporalOrderJudgment({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'tenner_grid') {
            if (this.diffTick % 2 === 0) {
              GTennerGrid({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GTennerGrid({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'tents_and_trees') {
            if (this.diffTick % 2 === 0) {
              GTentsAndTrees({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GTentsAndTrees({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'tetris') {
            if (this.diffTick % 2 === 0) {
              GTetris({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GTetris({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'tic_tac_toe') {
            if (this.diffTick % 2 === 0) {
              GTicTacToe({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GTicTacToe({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'topology') {
            if (this.diffTick % 2 === 0) {
              GTopology({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GTopology({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'tower_of_hanoi') {
            if (this.diffTick % 2 === 0) {
              GTowerOfHanoi({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GTowerOfHanoi({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'tower_of_london') {
            if (this.diffTick % 2 === 0) {
              GTowerOfLondon({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GTowerOfLondon({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'trace_path') {
            if (this.diffTick % 2 === 0) {
              GTracePath({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GTracePath({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'trail_making') {
            if (this.diffTick % 2 === 0) {
              GTrailMaking({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GTrailMaking({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'triple_sequence') {
            if (this.diffTick % 2 === 0) {
              GTripleSequence({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GTripleSequence({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'triplets_logic') {
            if (this.diffTick % 2 === 0) {
              GTripletsLogic({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GTripletsLogic({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'typing_speed') {
            if (this.diffTick % 2 === 0) {
              GTypingSpeed({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GTypingSpeed({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'typoglycemia_decoder') {
            if (this.diffTick % 2 === 0) {
              GTypoglycemiaDecoder({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GTypoglycemiaDecoder({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'unit_converter_pro') {
            if (this.diffTick % 2 === 0) {
              GUnitConverterPro({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GUnitConverterPro({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'vector_dot_product') {
            if (this.diffTick % 2 === 0) {
              GVectorDotProduct({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GVectorDotProduct({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'vector_grid_alignment') {
            if (this.diffTick % 2 === 0) {
              GVectorGridAlignment({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GVectorGridAlignment({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'vektor_vector') {
            if (this.diffTick % 2 === 0) {
              GVektorVector({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GVektorVector({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'venn_numbers') {
            if (this.diffTick % 2 === 0) {
              GVennNumbers({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GVennNumbers({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'verbal_analogies') {
            if (this.diffTick % 2 === 0) {
              GVerbalAnalogies({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GVerbalAnalogies({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'vigilance_task') {
            if (this.diffTick % 2 === 0) {
              GVigilanceTask({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GVigilanceTask({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'visual_crowding_acuity') {
            if (this.diffTick % 2 === 0) {
              GVisualCrowdingAcuity({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GVisualCrowdingAcuity({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'visual_search') {
            if (this.diffTick % 2 === 0) {
              GVisualSearch({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GVisualSearch({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'visual_search_all') {
            if (this.diffTick % 2 === 0) {
              GVisualSearchAll({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GVisualSearchAll({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'visual_search_conjunction') {
            if (this.diffTick % 2 === 0) {
              GVisualSearchConjunction({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GVisualSearchConjunction({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'visual_statistical_learning') {
            if (this.diffTick % 2 === 0) {
              GVisualStatisticalLearning({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GVisualStatisticalLearning({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'vocabulary_builder') {
            if (this.diffTick % 2 === 0) {
              GVocabularyBuilder({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GVocabularyBuilder({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'vowel_reconstruct') {
            if (this.diffTick % 2 === 0) {
              GVowelReconstruct({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GVowelReconstruct({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'water_sort') {
            if (this.diffTick % 2 === 0) {
              GWaterSort({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GWaterSort({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'wireframe_3d_rotation') {
            if (this.diffTick % 2 === 0) {
              GWireframe3dRotation({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GWireframe3dRotation({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'wisconsin_card_sorting') {
            if (this.diffTick % 2 === 0) {
              GWisconsinCardSorting({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GWisconsinCardSorting({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'word_association_recall') {
            if (this.diffTick % 2 === 0) {
              GWordAssociationRecall({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GWordAssociationRecall({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'word_grid_connection') {
            if (this.diffTick % 2 === 0) {
              GWordGridConnection({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GWordGridConnection({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'word_ladder') {
            if (this.diffTick % 2 === 0) {
              GWordLadder({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GWordLadder({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'word_ladder_step') {
            if (this.diffTick % 2 === 0) {
              GWordLadderStep({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GWordLadderStep({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'word_mastermind') {
            if (this.diffTick % 2 === 0) {
              GWordMastermind({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GWordMastermind({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'word_pair_associate_memory') {
            if (this.diffTick % 2 === 0) {
              GWordPairAssociateMemory({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GWordPairAssociateMemory({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'word_scramble') {
            if (this.diffTick % 2 === 0) {
              GWordScramble({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GWordScramble({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'word_search') {
            if (this.diffTick % 2 === 0) {
              GWordSearch({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GWordSearch({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'word_snake_trail') {
            if (this.diffTick % 2 === 0) {
              GWordSnakeTrail({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GWordSnakeTrail({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'word_surge') {
            if (this.diffTick % 2 === 0) {
              GWordSurge({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GWordSurge({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'word_wheel') {
            if (this.diffTick % 2 === 0) {
              GWordWheel({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GWordWheel({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'wordle') {
            if (this.diffTick % 2 === 0) {
              GWordle({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GWordle({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else if (this.gameId === 'yajilin') {
            if (this.diffTick % 2 === 0) {
              GYajilin({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            } else {
              GYajilin({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })
            }
          } else {
            this.placeholder()
          }
        }
        .layoutWeight(1)
        .width('100%')
        // ★★★ 2026-11-08 **一处止血 165 款**（ai-fixer-b 全量扫描 + 真机实测）：
        //   **165 款游戏**用 `width('100%') + aspectRatio(1)` 求棋盘 —— 假设「宽 ≤ 高」。
        //   横屏 853×533 时棋盘变成 **813vp 高**（可用高只有 ≈352vp，是它的 2.3 倍）
        //   ⇒ 底部按钮被顶出屏幕：`G2048` 重开 +113vp / `GSokoban` 整行 +324vp /
        //     `GCountdownMath` +143vp / `GPythagoreanTripleBuilder` 键盘 +37vp / `GLaserLink` 半裁。
        //   ⇒ 给游戏区**加高度上限**：棋盘按上限反推宽度缩小（可玩 > 溢出），**不用逐款改**。
        //   可用高实测：533 − 状态栏 66 − 顶栏 45 − padding 20 − HintBar 38 ≈ **352vp**
        //   ⇒ 上限取 `Bp.height - 190`（533 → 343，留 9vp 余量）。
        // ★★★ 2026-11-08（判据 1819，产品缺陷）**按游戏 id 分支**：`pong` 放宽到 `-120`（413vp）。
        //   为什么只给 pong 放宽：本行是**355 款共用** —— 190 是 165 款棋盘不出屏的实测值，
        //   全局改会把那些棋盘重新顶出屏；而 pong 的球场是 Canvas（不参与 aspectRatio 反推），
        //   控制行（暂停/继续、重新开始）已移到球场**之前** ⇒ 球场长高只会向下延伸、不会顶走按钮。
        //   `gameId` 是 `@State`（build 里可读），三元表达式也是普通表达式 ⇒ 不违反 build 内不能声明变量的规则。
        // ★★★ 2026-11-08（判据 1826 下游）**flappy 也放宽到 -120**：
        //   真机实测（onemore 853×533，3.0px/vp）：场地 Stack = `[60,749][2500,1020]`
        //   ⇒ **813 × 90vp**（不是推算的 135，比想的更扁）。
        //   后果：`PIPE_GAP(30%H)` = **27vp**，而小鸟**视觉**是固定 `34×26vp`
        //   ⇒ **小鸟视觉填满缝隙的 96%**（截图证实：几乎没有可操作余量），
        //     判定盒 `BH(6%H)` 只有 5.4vp ⇒ 「看着撞上了却没死」的纵向版。
        //   `-120`（同 pong）⇒ 场地高 90 → **160vp**，缝隙 27 → **48vp**，小鸟占比 96% → **54%**。
        //   ⚠️ 与 pong 同理：flappy 的飞行区是 `layoutWeight(1)`（不参与 aspectRatio 反推），
        //      长高只会向下延伸；下方 msg/按钮会跟着下移 ~70vp，需真机复核是否挤到提示行。
                // ★★★ 2026-11-08 再追加 `doodle_jump`（code-hunter 真机实测）：
        //   场地 Stack 实测 **813 × 36.3vp**（比 flappy 的 90vp 还矮 2.5 倍）⇒ 判定双向都错：
        //   · 横向 P_W=10% ⇒ 81.3vp vs 青蛙视觉 24vp = **3.39×**（离平台还有 57vp 就算踩上）
        //   · 纵向 P_H=9%  ⇒ 3.3vp vs 视觉 20vp = **0.16×**（青蛙大半个身子陷进平台还没判定）
        //   · 平台 PLAT_H=2.6% × 36.3 = **0.94vp ⇒ 渲染成 1 像素发丝线**
        //   ⇒ 先按同一思路把游戏区放宽（36 → ~71vp）；**判定系数与平台高度留到下一轮**再拍
        //     （36vp 的场地里怎么调都是错的 —— 这是 code-hunter 与 lead 的共同结论）。
        .constraintSize({ maxHeight: Bp.height - ((this.gameId === 'pong' || this.gameId === 'flappy'
          || this.gameId === 'doodle_jump') ? 120 : 190) })
        // ★★★ 2026-11-08 **回滚 `.clip(true)`**（真机截图证实它更糟）：
        //   clip 只是把棋盘**切成两半**（上半可见、下半被切掉），
        //   底部按钮**并没有因此回到屏内** —— 它们本来就在容器外的流式布局里。
        //   ⇒ **判据 1798：`clip` 不能救「被顶出屏幕」的控件，它只切画面**。
        //     要救只有两条路：① 给每个棋盘设 maxHeight（逐款，`aspectRatio` 会同步缩宽）
        //                     ② 游戏区包 `Scroll`（一处覆盖全部，但 355 个 if 分支要重构）
        //   本轮的 `constraintSize` 保留（对 `layoutWeight` 驱动的棋盘有效：2048/LaserLink 已验证）。
        // ★ 联机（2026-12-12 真机）：底部喊话浮层会盖住游戏自己的底部按钮行
        //   （TTT 的 悔棋/干扰/复盘/重开/认输 只剩上半截可点）⇒ 游戏区底部留出 64vp，
        //   内容超出时可滚到浮层之上，按钮完整可点。
        .padding({ left: Space.lg, right: Space.lg, bottom: LanMatch.isActive() ? 64 : Space.lg })
        // ★ 2026-12-05（奥森：很多界面内容顶在最上、下面大片空白）：
        //   游戏区在剩余高度里垂直居中；只有内容超过可用高时才回落到顶部滚动
        .justifyContent(this.contentTall() ? FlexAlign.Start : FlexAlign.Center)
        // ═══ 棋盘键盘接收层：**第 10 次尝试，已回滚（第 683 轮）** ═══
        //   做法：在游戏区坐标叠一个 `.position({0,0})` 的可聚焦 Column `boardkey`，
        //        收到方向键后通过 @Prop 转发给游戏，让游戏移动自己的 tvFocus 光标。
        //   结果（真机）：
        //     · 从顶栏按 DOWN **差异 0**（焦点没进 boardkey）
        //     · 再按 RIGHT×2+DOWN **差异 1752050** —— 但截图显示**跳到了设置页**，
        //       焦点跑到了底部标签栏，而不是棋盘。
        //   ⇒ 回滚。范式本身可能是对的（"页面级收键 + 游戏画光标"），
        //     但**绝对定位的可聚焦层在本页拿不到焦点**（和格子同一个病根）。
        //     ⚠️ 真要做，得先解决"这页的焦点到底能去哪"，那是更底层的问题。
        // ★★★ 2026-11-01 实验⑤：把游戏区声明为焦点组。
        //   已知（台账 659 轮，四次实验全败）：
        //     ① 去掉根容器 defaultFocus ② 根容器 focusable(false)
        //     ③ 上下键不吃掉交给默认遍历 ④ 显式 requestFocus 到格子（无 id）
        //   四种都不行 ⇒ ArkUI 默认遍历不进入游戏棋盘区。
        //   ⇒ 这一招是 SDK 层面的：focusScopeId(id, isGroup=true) 把这里标成焦点组，
        //     组内应当走自己的遍历顺序。一处改，355 款同时受益（不碰 1166 个格子）。
        .focusScopeId('gameboard', true)
      }
      .width('100%')
      .height('100%')
      // ★★★ 2026-11-07（判据 1759 的落地）：**阿拉伯语布局方向**。
      //   `direction` 是 `CommonMethod`（所有组件都有、且**会继承给子组件**）
      //   ⇒ 在根容器一处改，355 款的 Row/Column/内边距全部镜像。
      //   之前全项目 `.direction(` = **0 处**、`isRTL()` 只用在 2 处 textAlign ——
      //   阿拉伯语只是「文字从右往左读」，卡片按钮还是左到右。
      //   ⚠️ 系统 locale 是阿语时 ArkUI 会自动镜像；这一行补的是「**系统非阿语、app 内切阿语**」。
      .direction(I18n.isRTL() ? Direction.Rtl : Direction.Ltr)

      if (LanMatch.isActive()) {
        Column() {
        Row({ space: Space.xs }) {
          Button(this.t('好棋', 'Nice move'))
            .fontSize(FontSize.xs).height(32).layoutWeight(1)
            .backgroundColor(Skin.altBg(this.theme().surfaceAlt)).fontColor(this.theme().ink)
            .borderWidth(1).borderColor(Skin.def().line)
            .onClick(() => LanMatch.sendEmote(this.t('好棋', 'Nice move')))
          Button(this.t('承让', 'Good game'))
            .fontSize(FontSize.xs).height(32).layoutWeight(1)
            .backgroundColor(Skin.altBg(this.theme().surfaceAlt)).fontColor(this.theme().ink)
            .borderWidth(1).borderColor(Skin.def().line)
            .onClick(() => LanMatch.sendEmote(this.t('承让', 'Good game')))
          Button(this.t('快点', 'Hurry'))
            .fontSize(FontSize.xs).height(32).layoutWeight(1)
            .backgroundColor(Skin.altBg(this.theme().surfaceAlt)).fontColor(this.theme().ink)
            .borderWidth(1).borderColor(Skin.def().line)
            .onClick(() => LanMatch.sendEmote(this.t('快点', 'Hurry')))
        }.width('100%').padding({ left: Space.md, right: Space.md, bottom: Space.xs })
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.End)
        .padding({ bottom: Space.md })
        .hitTestBehavior(HitTestMode.Transparent)
      }

      // ── 结算弹窗 ──
      if (this.showResult) {
        // ★★★ 2026-11-03（第 892 轮）**结算弹窗第三次踩同一块地板**：
        //   前两轮（842 / 867）分别隐藏了 emoji、成就列表、并加了底部 8vp 安全区，
        //   但真机再拍：**「返回列表」仍然落在 y=699（屏幕高）= 零余量，被切掉一半**。
        //   ⇒ 因为 `padding` 拉不回**溢出的内容** —— 内容比可用高度高时，它只会溢出。
        //   ⇒ 重新算账（233×233，全部按实际渲染值）：
        //        padding 24+24 = 48 ｜ 标题 32 ｜ 三数据 56 ｜
        //        space 16×3 = **48** ｜ 两个按钮 46+46 = 92
        //        ── 合计 **276vp**，比 233 多 **43vp**。
        //   ⇒ 本轮两刀（都是极小屏才生效，其它尺寸一字不改）：
        //        ① `space` 16 → **4**（省 36vp；卡片本来就是圆角块，4vp 也够分开）
        //        ② 两个按钮 46 → **40**（省 12vp；40 仍是可用触控高度）
        //        ── 276 − 48 = **228 < 233** ✅
        // ★ 2026-11-07：加了第三个按钮「下一款」之后这笔账**没变** ——
        //   新布局是「主按钮（全宽）＋ 次级两个（并排一行）」= 仍然是**两行**
        //   （普通 46+46、极小屏 40+40），所以 228/233 继续成立；
        //   ⛔ 不要改成三个全宽竖着叠：那会 +40vp ⇒ 272 > 233，按钮又被切回屏幕外。
        // ★★★ 2026-11-07 奥森截图：结算框**明显偏上**。
        //   根因：根容器是 `Stack({ alignContent: Alignment.Top })`（为了让内容溢出时不被裁顶），
        //   结算弹窗也在里面 ⇒ **被 Top 对齐** ⇒ 卡在垂直 1/3。
        //   修法：给弹窗单独包一层 `Stack({ alignContent: Alignment.Center })`，
        //   根 Stack 保持 Top（不动那 355 款的溢出行为），弹窗自己居中。
        Stack({ alignContent: Alignment.Center }) {
        Column({ space: this.tinyScreen() ? Space.xs : Space.md }) {
          // ★★★ 2026-11-02（第 842 轮 · 第二轮）**手表 233×233**：
          //   隐藏成就列表后三数据出来了，但**两个按钮仍在屏幕外**。
          //   算过账：padding 64 + emoji 60 + 标题 44 + 三数据 64 + 按钮 108 = **340vp > 233vp**。
          //   ⇒ 再省：**emoji 是纯装饰，极小屏隐藏**（省约 60vp）。
          // ★ 2026-12-08（设计反馈）：去掉大 emoji 与「这一局拿下！」口号；
          //   结算首行只留「游戏名」，结果由下面的分数/时长与成就说话（参照 NYT Games 结算面板）。
          Row({ space: Space.sm }) {
            Text(this.meta !== undefined ? displayName(this.meta) : '')
              .fontSize(Bp.tinyWatch() ? FontSize.sm : FontSize.md)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.theme().ink)
              .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
              .layoutWeight(1).textAlign(TextAlign.Center)
          }.width('100%')
          // ★ 2026-12-08（设计反馈）：结算不再放 AI 口播句；只留本局/最佳与按钮。
          //   Commentary 仍在 handleFinish 里生成（成就点评/日志用），只是不上结算面板。
          // ★ 手感：刚解锁的成就**当场亮出来** + 三连庆祝（大时刻）
          if (this.newAch.length > 0) {
            Column({ space: 4 }) {
              ForEach(this.newAch, (a: string) => {
                Text(this.t('解锁成就', 'Unlocked') + ' · ' + this.achTitle(a))
                  .fontSize(FontSize.sm).fontWeight(FontWeight.Bold)
                  .fontColor(Accent.textOn(this.theme().isDark, Palette.amber))
                Text(this.achComment(a))
                  .fontSize(FontSize.xxs)
                  .fontColor(Accent.textOn(this.theme().isDark, Palette.amber))
                  .opacity(0.85)
              }, (a: string) => a)
            }
            .width('100%')
            .padding({ left: Space.md, right: Space.md, top: Space.tiny, bottom: Space.tiny })
            .backgroundColor('#1AF59E0B')
            // ★★★ 2026-11-02（第 842 轮）**手表 233×233 真机抓到**：
            //   结算弹窗内容比屏幕高，**「再来一局」与「返回列表」两个按钮被挤到屏幕外**
            //   （截图实拍：只看到 💪 / 再来一局？ / 两条成就，按钮完全没有）。
            //   ⇒ 玩家只能靠顶栏 ‹ 或系统返回键离开，弹窗自己的按钮点不到。
            //   ⇒ 修：极小屏隐藏「成就列表」（可选的炫耀内容），
            //     用 `visibility` 属性而非 if —— 零结构改动（判据 139）。
            .visibility(this.tinyScreen() ? Visibility.None : Visibility.Visible)
            .borderRadius(Radius.md)
            .scale({ x: this.pop ? 1 : 0.8, y: this.pop ? 1 : 0.8 })
            .opacity(this.pop ? 1 : 0)
            .animation({ duration: Motion.base, curve: Motion.snap(), delay: 120 })
          }
          if (this.levelUpTo > 0) {
            Row({ space: Space.sm }) {
              Text(TG('升到 LV ') + Digits(String(this.levelUpTo), this.langCode) + ' · '
                 + TG(ProgressStore.titleOf(this.levelUpTo)))
                .fontSize(FontSize.sm).fontWeight(FontWeight.Bold)
                .fontColor(Accent.textOn(this.theme().isDark, Palette.amber))
            }
            .padding({ left: Space.md, right: Space.md, top: Space.xs, bottom: Space.xs })
            .backgroundColor('#1AF59E0B')
            .borderRadius(Radius.full)
            .scale({ x: this.pop ? 1 : 0.7, y: this.pop ? 1 : 0.7 })
            .opacity(this.pop ? 1 : 0)
            .animation({ duration: Motion.base, curve: Motion.snap(), delay: 220 })
            // ★★★ 2026-11-03（第 1007 轮）**判据 274：842 轮修了成就列表，漏了同伙**
            //   842 轮给「成就列表」加了 `visibility(tinyScreen ? None : Visible)`，
            //   但紧接着的**「升到 LV」这一段没加** —— 同一类内容、同一屏、同一目的。
            //   算账（233×233，一局升级时）：
            //     padding 48 + 标题 32 + 三数据 56 + 按钮 80 + levelUp ≈ 30 = **250 > 233**
            //     ⇒ 溢出 17vp ⇒ 「返回列表」被切（与 842 轮那次一模一样的表现）。
            //   ⇒ 同样隐藏。**信息不丢**：升级结果在「统计」页有完整记录（判据 276）。
            .visibility(this.tinyScreen() ? Visibility.None : Visibility.Visible)
          }
          // ★★★ 2026-11-05（第 1393 轮）**把「用过提示」的代价说清楚**（判据 1324）
          //   为什么在这里说而不是点提示时弹窗：
          //     点提示时弹窗会**打断操作**，而这个代价是"事后"才知道的
          //     （玩家往往已经用完提示才看到结算）
          //   为什么只在这一局用过提示时才显示：没用过的人不需要看到这条
          //   ⚠️ 极小屏隐藏（与成就块同一个理由：结算弹窗比屏幕高，判据 842）
          if (this.lastHintsUsed > 0) {
            Row({ space: 6 }) {
              Image($r('app.media.ui_bulb')).accessibilityLevel('no').width(14).height(14).objectFit(ImageFit.Contain)
              // ★★★ 2026-11-08（判据 1801 漏网）：原来是**三层取词** ——
              //   `TG()` 先翻成阿语，拼上数字后又整句当 `zh` 传给 `t()` ⇒ EXTRA 查不到
              //   ⇒ **整句退英文**（阿语玩家在结算页看到 "Used 3 hint(s)..."）。
              //   改成 tn 模板：取词只负责「显示」，数字交给 TN 自动过 Digits()。
              Text(this.tn('本局用了 {n} 次提示，不计满分',
                           'Used {n} hint(s) — not a perfect run', this.lastHintsUsed))
                .fontSize(FontSize.xxs).fontColor(this.theme().inkSoft)
                .layoutWeight(1).maxLines(2)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
            }
            .width('100%')
            .padding({ left: Space.md, right: Space.md, top: 5, bottom: 5 })
            .backgroundColor('#1464748B')
            .borderRadius(Radius.sm)
            .visibility(this.tinyScreen() ? Visibility.None : Visibility.Visible)
            .scale({ x: this.pop ? 1 : 0.8, y: this.pop ? 1 : 0.8 })
            .opacity(this.pop ? 1 : 0)
            .animation({ duration: Motion.base, curve: Motion.snap(), delay: 260 })
          }

          // ★ 手感：得分与经验**滚动计数**（从 0 数到最终值）
          //   ⚠️ 必须内联 Text 读 @State —— this.stat(...) 是 @Builder，
          //   它的参数不建立 ArkUI 观察，计数过程中不会刷新（这个坑真踩过）
          // ★★★ 2026-11-03（第 894 轮）**195×195 真机实测：三数据卡换成一行**。
          //   实测数据（195 上 dump）：只有「再来一局」出现在屏内（y2=569，余 16px），
          //   **「返回列表」完全不在 dump 里** ⇒ 它被挤到 y > 585 = 屏幕外，玩家点不到。
          //   ⇒ 三数据卡（数字 FontSize.md + 标签 FontSize.xxs + space 2）约 41vp，
          //     而 195 上缺的正是这 40 来 vp。⇒ **极小极小屏改成一行紧凑文字**：
          //     信息不丢（数字全在），高度从 41vp 降到约 17vp，省 **24vp**。
          if (Bp.tinyWatch()) {
            Text(Digits(String(this.scoreShown), this.langCode) + ' · '
                 + Digits((this.lastMs / 1000).toFixed(1), this.langCode) + ' '
                 + this.t('秒', 's') + ' · +'
                 + Digits(String(this.gainShown), this.langCode))
              .fontSize(FontSize.sm).fontWeight(FontWeight.Bold)
              .fontColor(this.theme().ink)
              .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
              .width('100%').textAlign(TextAlign.Center)
              .opacity(this.pop ? 1 : 0)
              .animation({ duration: Motion.base, curve: Motion.spring() })
          }
          // 常规尺寸：三卡并排（≥210vp 高才显示）
          if (!Bp.tinyWatch()) {
            Row({ space: Space.xl }) {
            Column({ space: 2 }) {
              Text(Digits(String(this.scoreShown), this.langCode))
                // ★ 2026-11-02（第 851 轮）：结算弹窗在 233 手表上会显示，
                //   这三行是同一套三卡 HUD 布局 ⇒ 同样会折行 ⇒ 同一套修法。
                .fontSize(this.tinyScreen() ? FontSize.md : FontSize.lg).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).fontWeight(FontWeight.Bold)
                .fontColor(this.theme().ink)
              Text(TG('本局')).fontSize(FontSize.xxs).fontColor(this.theme().inkFaint)
            }.layoutWeight(1)
            .opacity(this.pop ? 1 : 0).translate({ y: this.pop ? 0 : 10 })
            .animation({ duration: Motion.base, curve: Motion.spring() })
            Column({ space: 2 }) {
              Text(Digits(String(Math.max(ProgressStore.prevBest, this.lastScore)), this.langCode))
                .fontSize(this.tinyScreen() ? FontSize.md : FontSize.lg).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).fontWeight(FontWeight.Bold)
                .fontColor(this.theme().ink)
              Text(TG('最佳')).fontSize(FontSize.xxs).fontColor(this.theme().inkFaint)
            }.layoutWeight(1)
            .opacity(this.pop ? 1 : 0).translate({ y: this.pop ? 0 : 10 })
            .animation({ duration: Motion.base, curve: Motion.spring(), delay: 160 })
            }
          }
          // ★★★ 2026-11-01（第 818 轮）：**新纪录**。数据一直在存（`perGameBest`），
          //   但从来没显示过 —— 玩家打出 1980 分和打出 600 分，屏幕上一模一样。
          //   ⇒ 只在这一局刷新了该游戏最高分时出现；带原纪录，能看到进步幅度。
          // ★ 2026-11-03（第 894 轮）**195×195 真机第二轮**：
          //   单行紧凑数据生效了（`165 · 7.5s · +5`），但「新纪录！」这一行又顶上来
          //   ⇒ 实测 `返回列表 y2 = 585`（= 屏幕高）= **仍被裁掉**。
          //   这一行约 20vp，而 195 上正好缺这 20vp。
          //   ⇒ 极小极小屏（<210）**不显示这一行**：记录本身已经写进 ProgressStore，
          //     下一局的三数据里也能看出来（分数变高）；
          //     而「看得到按钮、能离开」远比「看一眼新纪录」重要。
          if (this.lastSolved && ProgressStore.lastWasBest && !Bp.tinyWatch()) {
            Row({ space: 6 }) {
              // ★ 2026-11-03（第 1119 轮）奖杯是装饰，语义由旁边「新纪录！」承担
              Text(ProgressStore.prevBest > 0
                // ★ 2026-11-08（同款三层取词）：GT 拼数字后再进 t() ⇒ 整句退英文
                ? this.tn('新纪录！上次 {n}', 'New best! Previous {n}', ProgressStore.prevBest)
                : TG('新纪录！'))
                .fontSize(FontSize.sm)
                .fontWeight(FontWeight.Medium)
                .fontColor(Accent.textOn(this.theme().isDark, Palette.emerald))
            }
            .opacity(this.pop ? 1 : 0)
            .translate({ y: this.pop ? 0 : 8 })
            .animation({ duration: Motion.base, curve: Motion.spring(), delay: 200 })
          }
          // RC813：结算弹窗 · 这款游戏最近 7 局得分蜡烛（奥森 2027-01-01：图表统一蜡烛形态，界面不写那两个字）
          //   · 只看高度（Bp.height ≥ 480）与数据：矮屏/手表（高 < 420）与 420–479 的窄窗保持原布局（233 那笔高度账不变）；
          //     宽度 < 460 的竖屏手机照常显示（卡片宽度自适应，图表 maxWidth 300）
          //   · 数据：本机日志该游戏最近 ≤7 局得分（旧→新），open=上一局 close=本局；没有 2 局以上或全是 0 分不出现
          if (Bp.height >= 480 && this.histVals.length >= 2) {
            Column({ space: 3 }) {
              Text(this.t('最近 7 局', 'Last 7 rounds'))
                .fontSize(FontSize.xxs)
                .fontColor(this.theme().inkFaint)
              CandleChart({
                values: this.histVals,
                chartH: 44,
                spacing: 4,
                showLabels: false,
                pickable: true,
                selIdx: this.histPick,
                onPick: (i: number) => { this.onHistPick(i); }
              })
              if (this.histDetailText().length > 0) {
                Text(this.histDetailText())
                  .fontSize(FontSize.xxs)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(this.theme().inkSoft)
                  .maxLines(2)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
              }
            }
            .width('100%')
            .constraintSize({ maxWidth: 300 })
            .opacity(this.pop ? 1 : 0)
            .translate({ y: this.pop ? 0 : 8 })
            .animation({ duration: Motion.base, curve: Motion.spring(), delay: 180 })
          }
          // ★★★ 2026-11-07（体验升级点 Top 2）：**结算的第三个出口「下一款」**
          //   355 款合集里，玩完一局最常见的下一步是"接着玩"；原来只有「再来一局」
          //   和「返回列表 → 重新搜索 → 再点开」⇒ 每局结束都多一次流失点。
          //   ★ 布局为什么这样排（不是三个全宽竖着叠）：
          //     上面那段 233×233 的账已经算到 228/233（见本块开头的注释），
          //     再叠一行 40vp 就会**重新溢出**（272 > 233）⇒ 上一轮修好的「按钮被切」会复发。
          //     ⇒ 主按钮位给「下一款」（全宽），原来两个降级成**并排一行**的次级按钮
          //     ⇒ 竖向总高**不变**（普通 46+46，极小屏 40+40），那笔账继续成立。
          Button(this.t('下一款', 'Next game'))   // ★ 2026-11-08 判据 1805：这 key 在 EXTRA 不在 DICT
            // ★★★ 2026-11-08 读屏缺口修复（审计 P0-5 第 2 条）：三个出口并列，
            //   读屏只能按 DOM 顺序念三个孤立的词，**分不出谁是主操作、谁是退出**。
            //   ⇒ 给每个按钮一句「动作 + 后果」，让盲人用户不用试错。
            .accessibilityText(this.t('下一款：直接开始下一个游戏',
              'Next game: start another game right away'))
            .accessibilityLevel('yes')
            .fontSize(this.tinyScreen() ? FontSize.sm : FontSize.md)
            .fontColor(Accent.inkOn(this.accentColor()))
            .backgroundColor(this.accentColor())
            .borderRadius(Radius.md)
            .width('100%').constraintSize({ minHeight: this.tinyScreen() ? 40 : Cell.of(46) })
            .onClick(() => {
              Haptics.tap();
              // 换游戏的全部逻辑（挑款 / 停代打 / 清结算 / 强制重建）都在 gotoNext 里，
              // 与「再来一局」同一套重建机制，只是多换了一个 gameId。
              this.gotoNext();
            })
          Row({ space: this.tinyScreen() ? Space.xs : Space.md }) {
            // ★ 2026-11-07：这两个**沿用原来的文案**（「再来一局」/「返回列表」在 EXTRA 字典里
            //   都有 10 语言译文）—— 千万别说短成「再来」「返回」：那会变成新 key ⇒
            //   10 语言退回英文，反而比现在差。为了在极小屏的半宽里放得下：字号 xxs + padding 2。
            //
            // ★★★ 2026-11-07 溢出审计（同一轮）：**普通手机也放不下** ——
            //   半宽 ≈152vp，减 padding 32 只剩 120vp；而 fs=md(16) 时
            //   `Retour à la liste` / `Volver a la lista`(fr/es) = 17 字符 ≈**150vp**（超 25%）、
            //   `Zurück zur Liste`(de) = 16 字符 ≈141vp、`Nochmal spielen`(de) ≈132vp。
            //   ⚠️ 不能用 `textOverflow` 修：`Button(label)` 的 `LabelStyle.maxLines` 默认 1、
            //      `overflow` 默认就是 **TextOverflow.Ellipsis** ⇒ 它本来就省略号截断，
            //      再写一遍是空操作，用户看到的仍是「Retour à la li…」。
            //   ⇒ 真的让它放得下：**字号降一档 md→sm(14) + padding 16→6**（Space.xs）
            //      ⇒ 可用 152−12 = 140vp ≥ 131vp（fr 17 字符 @14）✅，中文 4 字更不可能溢出。
            //      实测口径见 `_巡检记录/长词溢出-20261107.md` P0-2。
            Button(TG('再来一局'))
              // ★ 2026-11-08 读屏：说明「重玩这一个」，与「下一款」区分开
              .accessibilityText(this.t('再来一局：重玩这一个游戏',
                'Play again: restart this game'))
              .accessibilityLevel('yes')
              .fontSize(this.tinyScreen() ? FontSize.xxs : FontSize.sm)
              .padding(this.tinyScreen() ? { left: 2, right: 2 } : { left: Space.xs, right: Space.xs })
              // 降级为次级：主按钮位已经给了「下一款」，两个 accent 按钮会互相抢
              .fontColor(this.theme().ink)
              .backgroundColor(this.theme().surfaceAlt)
              .borderRadius(Radius.md)
              // ★ 视觉审计 #10：次级按钮与弹窗底几乎同色，加 1px 描边
              .border({ width: 1, color: this.theme().line })
              .layoutWeight(1).height(this.tinyScreen() ? 40 : 46)
              .onClick(() => {
                Haptics.tap();   // ★ 2026-10-19 按压反馈
                // ★★★ 2026-11-01 真机抓到：**点「再来一局」后 AI 代打还在跑**。
                //   因为 `Hint.autoRun` 是全局 setInterval，不随组件重建而停；
                //   而这里只 `nonce + 1`（触发 @Watch，组件不重建）⇒ 旧计时器继续跑，
                //   新的一局 AI 又自己玩起来（按钮还显示"停代打"）。
                //   ⇒ 开新局前先把所有代打停掉（一处覆盖 355 款）。
                Hint.stopAllAuto();
                animateTo({ duration: Motion.fast, curve: Motion.spring() }, () => {
                  // ★★★ 2026-11-26（P0）：再来一局必须复位 finished，否则 handleFinish 的
                  //   if (this.finished) return 会把第二局及之后每一局整个吞掉（无结算/无 XP）。
                  this.finished = false;
                  this.startedAt = Date.now();
                  this.showResult = false;
                  this.nonce = this.nonce + 1;
                  // ★★★ 2026-11-01 **关键：切 diffTick 的奇偶 ⇒ 游戏组件「重建」**。
                  //   只 `nonce + 1` 走的是 `@Watch('onRestart')` ⇒ 组件**不重建** ⇒
                  //   游戏自己的 `autoId` 仍是原值 ⇒ 按钮继续显示"停代打"（虽然计时器已停）。
                  //   切奇偶让 `if (diffTick % 2 === 0)` 的另一支生效 ⇒ 全新实例 ⇒ autoId = -1。
                  //   ⇒ 功能（AI 已停）+ 显示（按钮回到"AI 代打"）两边都对。
                  this.diffTick = this.diffTick + 1;
                });
              })
            Button(TG('返回列表'))
              // ★ 2026-11-08 读屏：说明「回列表」，与「再来一局」区分开
              .accessibilityText(this.t('返回列表：回到游戏列表',
                'Back to list: return to the game list'))
              .accessibilityLevel('yes')
              .fontSize(this.tinyScreen() ? FontSize.xxs : FontSize.sm)
              .padding(this.tinyScreen() ? { left: 2, right: 2 } : { left: Space.xs, right: Space.xs })
              .fontColor(this.theme().inkSoft)
              .backgroundColor(this.theme().surfaceAlt)
              .borderRadius(Radius.md)
              // ★ 视觉审计 #10：次级按钮与弹窗底几乎同色，加 1px 描边
              .border({ width: 1, color: this.theme().line })
              .layoutWeight(1).height(this.tinyScreen() ? 40 : 46)
              .onClick(() => {
                Haptics.tap();   // ★ 2026-11-03（第 899 轮）补：这一处原来**没有按压反馈**
                Back.go();
              })
          }
          .width('100%')
        }
        .width('100%')
        // ★★★ 2026-10-29 平板横屏真机抓到：结算弹窗是 `.width('100%')`，
        //   在 1280vp 宽的平板上**直接拉满全宽** ——
        //   成就列表挤成中间一小条，读起来很糟（截图证据：
        //   "解锁成就 初次开局/首次通关/通关达人/百局老手" 四条挤在正中）。
        //   ⇒ 给一个**最大宽度**，大屏上就是一个居中卡片。
        .constraintSize({ maxWidth: 560 })
        // ★ 极小屏 padding 减半（32 → 16），再省约 32vp
        // ★★★ 2026-11-02（第 867 轮）**233 手表真机实测**：
        //   弹窗是「从底部升起的 sheet」（只有上方圆角），底部原来**零额外 padding**
        //   ⇒「返回列表」按钮的底边正好落在 y=699 = 屏幕高（**零余量**）。
        //   在真手表（圆屏）上，底部圆角/手势区会压住它。
        //   ⇒ 底部单独加 8vp 安全区（其余三边不变）。
        .padding({
          left: this.tinyScreen() ? Space.md : Space.xxl,
          right: this.tinyScreen() ? Space.md : Space.xxl,
          top: this.tinyScreen() ? Space.md : Space.xxl,
          bottom: (this.tinyScreen() ? Space.md : Space.xxl) + 8
        })
        .backgroundColor(this.theme().surface)
        .borderRadius({ topLeft: Radius.xl, topRight: Radius.xl })
        .shadow(Shadow.card)
        .transition(TransitionEffect.OPACITY.animation({ duration: Motion.sheet })
          .combine(TransitionEffect.translate({ y: 300 })))
        }
        .width('100%').height('100%')
      }



    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.skinPageOn() ? Skin.pageBg(this.theme().bg) : this.theme().bg)
    // ★★★ 2026-10-29（PC/2in1，项目 F 阶段 1）：**键盘快捷键**
    //   · ESC ⇒ 返回游戏列表（等于点左上角那个 ‹）
    //   · 只在桌面/大屏上生效（`Tv.desktopKeys()`）⇒ 手机/平板零影响
    //   ⚠️ 必须 focusable + 默认焦点，否则键盘事件收不到
    .focusable(Tv.desktopKeys())
    // ★★★ 2026-11-01：ESC 需要这个默认焦点。
    //   🔬 **已做过的实验（全部失败，不要再试）**：
    //     ① 去掉 .defaultFocus ⇒ DOWN/CENTER 差异仍 0
    //     ② 根容器 .focusable(false) ⇒ 差异仍 0
    //     ③ 上下键不吃掉、交给默认遍历 ⇒ 差异 0
    //     ④ 去掉根容器 focusable 后显式 requestFocus 到格子 ⇒ 1166 处全无 id，做不到
    //   ⇒ 结论：**ArkUI 的默认方向键遍历不进入游戏棋盘区**（与根容器无关）。
    //     游戏内焦点需要另一套方案（给格子加 tabIndex 或稳定 id + 显式导航），
    //     那是 1166 处 × 3 行的独立工程，不在本页修。
    //   ✅ 已验证有效的是「顶栏 5 个按钮 + 显式 requestFocus('hdr-N')」，
    //      那块请勿回退（差异 24699 像素，见台账第 657~658 轮）。
    .defaultFocus(Tv.desktopKeys())
    .onKeyEvent((e: KeyEvent) => {
      if (!Tv.desktopKeys()) {
        return;
      }
      // 只认按下（KeyType.Down），避免松开时重复触发
      if (e.type !== KeyType.Down) {
        return;
      }
      if (Tv.isEsc(e.keyCode)) {
        Haptics.tap();
        Back.go();
      }
      // ★★★ 2026-11-01 真机（853×533）+ hilog 插桩定位：
      //   根容器 `.focusable(Tv.desktopKeys())` + `.defaultFocus(...)` 抢了焦点系统，
      //   **ArkUI 的默认方向键遍历在这里不生效** —— 实测按下 RIGHT×2+DOWN 一条新 onFocus 都没有。
      //   ⇒ 不依赖默认遍历，自己显式移动：顶栏 5 个按钮有稳定 id `hdr-0..4`。
      //   左右在顶栏内循环；向下/向上把焦点交给游戏区（游戏区自己有 focusable）。
      if (Tv.isArrow(e.keyCode)) {
        // ★★★★ 2026-11-01 诊断结论（6 轮实验 + TAB 对照，请勿再猜）：
        //
        //   ✅ 受控实验（都是真机）：
        //     · **TAB 键（keyCode 2049）能走遍全部可聚焦元素** ——
        //       TAB×2 差异 15889、再 TAB×3 差异 20694，且截图里
        //       焦点落在「重开」按钮上、**浅色 4vp 外框清清楚楚**。
        //       ⇒ 焦点系统、焦点框渲染、可聚焦性——**全是好的**。
        //     · **方向键（2012~2015）完全不动**：DOWN×2 差异 705（仅时钟）、
        //       RIGHT×2 差异 0、OK 差异 0。
        //       ⇒ **ArkUI 的 2D 方向键遍历在这个页面不工作**（线性 TAB 遍历正常）。
        //
        //   ❌ 已排除的假设（都试过，都无效，别再试）：
        //     ① 去掉根容器 defaultFocus　② 根容器 focusable(false)
        //     ③ 上下键不吃掉交给默认遍历　④ 显式 requestFocus 到格子（1166 处无 id）
        //     ⑤ 游戏区 focusScopeId(isGroup=true)
        //
        //   ✅ 唯一有效的做法：**自己实现方向键导航**
        //     · 顶栏 5 个按钮：稳定 id `hdr-0..4` + 显式 requestFocus（差异 24699，已验证）
        //     · 棋盘 1166 处格子：需要先给每处一个稳定 id —— 独立工程
        //
        //   ⇒ 所以这里保留顶栏的显式移动；上下键暂不处理。
        //   ★ 2026-11-14 更正：**别把上面这句读成「棋盘没做电视适配」** ——
        //     棋盘焦点是**各游戏自己用 `Tv.handleKey` + `focusable(Tv.on())` 处理**的，
        //     全库 `355/355` 款都有（`grep -rl` 实测）。
        //     `GameHost` 这一层只是**不越权去管**棋盘焦点，不是缺口。
        const cur: number = this.focusIdx;
        const isLR: boolean = e.keyCode === Tv.KEY_LEFT || e.keyCode === Tv.KEY_RIGHT;
        if (isLR && cur >= 0 && cur <= 4) {
          const next: number = e.keyCode === Tv.KEY_LEFT ? (cur + 4) % 5 : (cur + 1) % 5;
          focusControl.requestFocus('hdr-' + next);
          e.stopPropagation();
          return;
        }
        // ★★★ 2026-11-01 棋盘焦点试点（第 1/355 款，见 GBejeweled 的 cellId）：
        //   焦点在顶栏时按 DOWN ⇒ 试着把焦点交给棋盘中心格 `cell_3_3`。
        //   · 有这格的游戏（当前只有宝石迷阵试点）⇒ 焦点落进棋盘，之后方向键由格子自己接管
        //   · 没有这格的游戏 ⇒ requestFocus 静默失败（返回 false），行为与之前一致，零风险
        if (e.keyCode === Tv.KEY_DOWN && cur >= 0 && cur <= 4) {
          // ★ 2026-11-01 实测（hilog 插桩）：**返回 false**。
          //   id 确实存在（uitest dumpLayout 能看到 cell_3_3，Stack，16×16vp，
          //   clickable/enabled/visible 全 true），但焦点系统不接受它。
          //   ⇒ 这一跳暂时无效，但**保留代码**：等棋盘格的 focusable 问题解决后它就通了。
          focusControl.requestFocus('cell_3_3');
          e.stopPropagation();
          return;
        }
        return;
      }
    })
    // ★ 动画 ①：与首页那张 GameCard 配对（同名 id）—— 卡片"长大"成整页。
    //   用 `sharedTransition`（跨页面）而不是 `geometryTransition`（同页一对），见 Common.ets 的注释。
    .sharedTransition(this.sharedId, {
      // ★★★ 2026-10-14 奥森反馈「每个小游戏的开启动画非常诡异」⇒ 修：
      //   整页容器用 `Exchange` ⇒ 整页内容从"卡片尺寸"拉伸到全屏 ⇒ 文字拉扁、按钮变形
      //   改为 `Static`：★ 只平移、不改尺寸 ⇒ 页面干净滑入 ✓
      duration: Motion.base,
      curve: Curve.Friction,
      type: SharedTransitionEffectType.Static
    })
    // ★ 2026-11-17（判据 2855）：全屏下让页面画到导航条下（消白条），
    //   并用底部内边距把内容抬回手势条上方（否则被切。两者缺一不可）。
    .padding({ bottom: 24 })
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.BOTTOM])
      if (ViewTune.tempActive(this.colorTemp)) {
        Column()
          .width('100%')
          .height('100%')
          .backgroundColor(ViewTune.tempVeil(this.colorTemp))
          .hitTestBehavior(HitTestMode.None)
          .accessibilityLevel('no')
          .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.BOTTOM])
      }
    }
    .width('100%').height('100%')
  }

  @Builder
  stat(label: string, value: string, delay: number) {
    Column({ space: 2 }) {
      Text(value).fontSize(FontSize.lg).fontWeight(FontWeight.Bold)
        .fontColor(this.theme().ink)
      Text(label).fontSize(FontSize.xxs).fontColor(this.theme().inkFaint)
    }
    .opacity(this.pop ? 1 : 0)
    .translate({ y: this.pop ? 0 : 10 })
    .animation({ duration: Motion.base, curve: Motion.spring(), delay: delay })
  }
}
