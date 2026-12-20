---
layout: post
title: "Sagalicious — саги с оркестрацией на TypeScript"
lang: ru
post_slug: sagalicious-orchestration-based-sagas
---

Некоторое время назад я написал библиотеку с открытым исходным кодом и совершил классическую ошибку разработчика:

**Так никому о ней и не рассказал.**

Она называется [**Sagalicious**](https://github.com/tom-dorofeyev/sagalicious). Это небольшая библиотека на TypeScript для процессов, в которых несколько операций должны завершиться успешно, а если что-то пошло не так, результаты уже выполненных действий нужно компенсировать.

## Оплата прошла. Отправка сорвалась.

Возьмём обработку заказа:

1. Создаём заказ.
2. Списываем оплату.
3. Резервируем товар на складе.
4. Отправляем заказ.

Если отправка сорвалась, деньги с клиента уже списаны, а товар всё ещё в резерве. Остановка процесса сама по себе не отменяет предыдущие действия.

В саге этим шагам соответствуют компенсирующие операции: снять резерв, вернуть деньги и отменить заказ. Оркестратор запускает процесс, а при сбое включает компенсацию.

Вы описываете действия и их компенсации. Sagalicious координирует их выполнение.

![Иллюстрация Sagalicious показывает успешную обработку заказа и сценарий со сбоем отправки, после которого снимается резерв, возвращается оплата и отменяется заказ.]({{ '/assets/images/sagalicious.jpg' | relative_url }})

## Опишите действие и его компенсацию

Установите пакет в своём проекте на Node.js:

```sh
npm install sagalicious
```

Если заказ уже создан, для оплаты, резерва и отправки нужны разные данные. Опишите DTO команды для каждой операции:

```typescript
import { createSaga, type Command } from 'sagalicious';
import { payments, inventory, shipping } from './order-services';

interface PaymentCommand extends Command {
  type: 'payment';
  data: {
    paymentId: string;
    customerId: string;
    amountCents: number;
    currency: string;
  };
}

interface InventoryCommand extends Command {
  type: 'inventory';
  data: {
    reservationId: string;
    items: { sku: string; quantity: number }[];
  };
}

interface ShippingCommand extends Command {
  type: 'shipping';
  data: {
    shipmentId: string;
    orderId: string;
    addressId: string;
  };
}
```

Поле `type` определяет, какой обработчик вызвать. Свойство `data` — часть выбранной нами структуры DTO. Sagalicious его не требует и передаёт объект команды обработчику как есть.

Теперь зарегистрируйте обработчики через [функциональный API](https://github.com/tom-dorofeyev/sagalicious#quick-start):

```typescript
const checkout = createSaga()
  .handler<PaymentCommand>('payment', {
    execute: async ({ data }) => {
      await payments.charge(data);
    },
    rollback: async ({ data }) => {
      await payments.refund(data.paymentId);
    },
  })
  .handler<InventoryCommand>('inventory', {
    execute: async ({ data }) => {
      await inventory.reserve(data);
    },
    rollback: async ({ data }) => {
      await inventory.release(data.reservationId);
    },
  })
  .handler<ShippingCommand>('shipping', {
    execute: async ({ data }) => {
      await shipping.createShipment(data);
    },
    rollback: async ({ data }) => {
      await shipping.cancel(data.shipmentId);
    },
  })
  .build();
```

Каждый обработчик получает данные, необходимые для выполнения своего действия и его отмены, если что-то пойдёт не так. Сервисы оплаты, склада и доставки здесь приведены для примера. В своём проекте вы подставите код приложения.

## Запустите процесс

Соберите список DTO в порядке выполнения:

```typescript
type CheckoutCommand =
  | PaymentCommand
  | InventoryCommand
  | ShippingCommand;

const commands: CheckoutCommand[] = [
  {
    type: 'payment',
    data: {
      paymentId: 'pay-123',
      customerId: 'customer-456',
      amountCents: 4999,
      currency: 'USD',
    },
  },
  {
    type: 'inventory',
    data: {
      reservationId: 'reservation-123',
      items: [{ sku: 'keyboard-01', quantity: 1 }],
    },
  },
  {
    type: 'shipping',
    data: {
      shipmentId: 'shipment-123',
      orderId: 'order-123',
      addressId: 'address-789',
    },
  },
];

try {
  const transaction = await checkout.execute(commands);
  console.log(transaction.status); // COMPLETED
} catch (error) {
  console.error('Checkout failed:', error);
}
```

Если оформить отправку не удастся, Sagalicious отменит завершённые шаги в обратном порядке: сначала снимет резерв, потом вернёт оплату. Шаг отправки, завершившийся ошибкой, и шаги, которые ещё не начались, будут пропущены. Исходная ошибка попадёт в блок `catch`.

Для восстановления после сбоя можно подключить [репозиторий транзакций](https://github.com/tom-dorofeyev/sagalicious#persistence) на базе вашей БД. В нём хранятся процесс и его состояние. Если компенсация завершится ошибкой, остальные операции отката остановятся, а транзакция останется в состоянии ожидания. У приложения будет запись, по которой можно разобраться в сбое и восстановиться. Репозиторий помогает с восстановлением, а повторные попытки и восстановление согласованности остаются задачей приложения.

## Наконец-то делюсь

Отдельное спасибо моему брату [Антону Дорофееву](https://www.linkedin.com/in/anton-dor5/). Его статья о транзакциях с двухфазной фиксацией в MongoDB на [coding4dummies.net](https://coding4dummies.net/) отчасти вдохновила меня на создание этой библиотеки.

Может, она никому не нужна. А может, кому-то пригодится.

В любом случае стоило рассказать о ней пораньше. 😄

Если в вашем процессе есть действия, для которых нужна компенсация, [установите Sagalicious](https://www.npmjs.com/package/sagalicious) и попробуйте подключить пару обработчиков. [Исходники и документация API лежат на GitHub](https://github.com/tom-dorofeyev/sagalicious).
