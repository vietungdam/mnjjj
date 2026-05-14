CREATE DATABASE IF NOT EXISTS SocialNetworkDB;
USE SocialNetworkDB;

CREATE TABLE users (
    user_id INT AUTO_INCREMENT PRIMARY KEY,
    username VARCHAR(50) UNIQUE NOT NULL,
    password VARCHAR(255) NOT NULL,
    email VARCHAR(100) UNIQUE NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE posts (
    post_id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT,
    content TEXT NOT NULL,
    is_deleted BOOLEAN DEFAULT FALSE,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE
);

CREATE TABLE comments (
    comment_id INT AUTO_INCREMENT PRIMARY KEY,
    post_id INT,
    user_id INT,
    content TEXT NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (post_id) REFERENCES posts(post_id) ON DELETE CASCADE,
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE
);

CREATE TABLE friends (
    user_id INT,
    friend_id INT,
    status VARCHAR(20) CHECK (status IN ('pending', 'accepted')),
    PRIMARY KEY (user_id, friend_id),
    CHECK (user_id != friend_id),
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
    FOREIGN KEY (friend_id) REFERENCES users(user_id) ON DELETE CASCADE
);

CREATE TABLE likes (
    user_id INT,
    post_id INT,
    PRIMARY KEY (user_id, post_id),
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
    FOREIGN KEY (post_id) REFERENCES posts(post_id) ON DELETE CASCADE
);

CREATE INDEX idx_posts_created_at ON posts(created_at);

CREATE VIEW view_user_info AS
SELECT 
    user_id, 
    username, 
    email, 
    created_at
FROM users;

CREATE VIEW view_post_statistics AS
SELECT 
    p.post_id, 
    p.content, 
    u.username, 
    COUNT(DISTINCT l.user_id) AS total_likes, 
    COUNT(DISTINCT c.comment_id) AS total_comments
FROM posts p
JOIN users u ON p.user_id = u.user_id
LEFT JOIN likes l ON p.post_id = l.post_id
LEFT JOIN comments c ON p.post_id = c.post_id
WHERE p.is_deleted = FALSE
GROUP BY p.post_id, p.content, u.username;

DELIMITER //

CREATE PROCEDURE sp_add_user(
    IN p_username VARCHAR(50),
    IN p_password VARCHAR(255),
    IN p_email VARCHAR(100)
)
BEGIN
    IF EXISTS (SELECT 1 FROM users WHERE email = p_email) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Email đã được sử dụng';
    ELSE
        INSERT INTO users (username, password, email) 
        VALUES (p_username, p_password, p_email);
    END IF;
END //

CREATE PROCEDURE sp_create_post(
    IN p_user_id INT,
    IN p_content TEXT,
    OUT p_new_post_id INT
)
BEGIN
    INSERT INTO posts (user_id, content) 
    VALUES (p_user_id, p_content);
    SET p_new_post_id = LAST_INSERT_ID();
END //

CREATE PROCEDURE sp_get_friends(
    IN p_user_id INT,
    IN p_limit INT,
    IN p_offset INT
)
BEGIN
    SELECT u.user_id, u.username, u.email
    FROM users u
    JOIN friends f ON (f.user_id = p_user_id AND f.friend_id = u.user_id) 
                   OR (f.friend_id = p_user_id AND f.user_id = u.user_id)
    WHERE f.status = 'accepted'
    LIMIT p_limit OFFSET p_offset;
END //

DELIMITER ;

INSERT INTO users (username, password, email) VALUES
('Dam Viet Ung', 'hashed_pass_123', 'ungdv@example.com'),
('Tom', 'hashed_pass_456', 'tom@example.com'),
('Monkey D. Luffy', 'hashed_pass_789', 'luffy.gear5@example.com');

INSERT INTO posts (user_id, content) VALUES
(1, 'Dự án web streaming mới hoàn thành giao diện cơ bản bằng Tailwind CSS.'),
(3, 'Gear 5 thực sự là đỉnh cao sức mạnh!'),
(2, 'Tối nay có ai làm vài trận Đấu Trường Chân Lý không?');

INSERT INTO likes (user_id, post_id) VALUES
(2, 1),
(3, 1),
(1, 2);

INSERT INTO comments (post_id, user_id, content) VALUES
(1, 2, 'Tuyệt vời, cho mình xem phần code JS nhé.'),
(2, 1, 'Hình ảnh ngầu quá!'),
(3, 1, 'Đợi mình code xong form đăng nhập đã nhé.');

INSERT INTO friends (user_id, friend_id, status) VALUES
(1, 2, 'accepted'),
(1, 3, 'accepted'),
(2, 3, 'pending');