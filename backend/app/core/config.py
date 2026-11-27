from pydantic import Field, HttpUrl, SecretStr, field_validator, model_validator
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    APP_NAME: str = "Healthcare App"
    DATABASE_URL: str
    REDIS_URL: str
    JWT_SECRET: str = Field(repr=False)
    JWT_EXPIRE_MINUTES: int = Field(default=60, gt=0)
    DEV_LOG_OTP: bool = False
    SUPABASE_URL: HttpUrl | None = None
    SUPABASE_PUBLISHABLE_KEY: SecretStr | None = None
    OPENAI_API_KEY: str | None = Field(default=None, repr=False)

    @field_validator("JWT_SECRET")
    @classmethod
    def validate_jwt_secret(cls, secret: str) -> str:
        if len(secret.strip()) < 32 or secret == "super-secret-jwt-key-change-in-production":
            raise ValueError("JWT_SECRET must be a random secret of at least 32 characters")
        return secret

    @model_validator(mode="after")
    def validate_supabase(self):
        if self.SUPABASE_URL is None and self.SUPABASE_PUBLISHABLE_KEY is None:
            return self
        if self.SUPABASE_URL is None or self.SUPABASE_PUBLISHABLE_KEY is None:
            raise ValueError("Set both SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY")

        url = self.SUPABASE_URL
        if (
            url.scheme != "https"
            or url.username is not None
            or url.password is not None
            or url.path not in (None, "/")
            or url.query is not None
            or url.fragment is not None
        ):
            raise ValueError("SUPABASE_URL must be the HTTPS project URL")
        if not self.SUPABASE_PUBLISHABLE_KEY.get_secret_value().startswith("sb_publishable_"):
            raise ValueError("SUPABASE_PUBLISHABLE_KEY must be a Supabase publishable key")
        return self

    model_config = SettingsConfigDict(
        env_file=".env",
        env_file_encoding="utf-8",
        extra="ignore",
        hide_input_in_errors=True,
    )


settings = Settings()
