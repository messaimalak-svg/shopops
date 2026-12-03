package com.amazon.sample.ui.config.chat;

import lombok.extern.slf4j.Slf4j;
import org.springframework.ai.chat.client.ChatClient;
import org.springframework.ai.openai.OpenAiChatModel;
import org.springframework.ai.openai.OpenAiChatOptions;
import org.springframework.boot.autoconfigure.condition.ConditionalOnBean;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

@Configuration
@Slf4j
@ConditionalOnBean(ChatProperties.class)
@ConditionalOnProperty(
    prefix = ChatProperties.PREFIX,
    name = "provider",
    havingValue = "openai"
)
public class OpenAIChatConfig {

    @Bean
    public ChatClient chatClient(
        ChatProperties properties,
        OpenAIChatProperties openaiProperties
    ) {
        log.warn("Creating OpenAI chat client");

        var modelOptions = OpenAiChatOptions.builder()
            .baseUrl(openaiProperties.getBaseUrl())
            .apiKey(openaiProperties.getApiKey())
            .model(properties.getModel())
            .temperature(properties.getTemperature())
            .maxTokens(properties.getMaxTokens())
            .build();

        var chatModel = OpenAiChatModel.builder()
            .options(modelOptions)
            .build();

        return ChatClient.create(chatModel);
    }
}
