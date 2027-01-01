cmake_minimum_required( VERSION 3.21 FATAL_ERROR )

target_compile_options( ${PROJECT_NAME}
    PRIVATE "SHELL:-I ${CMAKE_CURRENT_SOURCE_DIR}" )

target_sources( ${PROJECT_NAME}
    PRIVATE Init.s
    PRIVATE Input.s 
    PRIVATE BigHero.s
    PRIVATE Weapon2.s
    PRIVATE Bullet.s
    PRIVATE MeleeCrab.s
    PRIVATE Stage.s
    PRIVATE Collision.s
    PRIVATE HUD.s
    PRIVATE Effects.s
    PRIVATE EnemyAI.s
    PRIVATE EnemyBullets.s
    PRIVATE ShooterCrab.s
    PRIVATE StomperCrab.s
    PRIVATE SpecialItems.s
    PRIVATE FlyingCrab.s
    PRIVATE MiniCrabSwarm.s
    PRIVATE MediumCrab.s
    PRIVATE CrateEnemy.s
    PRIVATE BossArena.s
    PRIVATE ChemicalBoss.s
    PRIVATE Altern8Boss.s
    PRIVATE SkyArena.s
    PRIVATE SkyMiniHero.s
    PRIVATE SkyMiniCrab.s)
